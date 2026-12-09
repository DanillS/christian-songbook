/// Read/write access to songs, search and tags.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../db/app_database.dart';
import '../models/song.dart';
import '../search/query_encoder.dart';
import '../search/text.dart';
import '../search/vectors.dart';

/// Which engine produced the semantic part of a result set.
enum SemanticEngine { none, tfidf, onnx }

class SearchOutcome {
  const SearchOutcome({
    required this.items,
    required this.terms,
    required this.semantic,
    required this.elapsedMicros,
    this.engine = SemanticEngine.none,
  });

  final List<SongSummary> items;
  final List<String> terms;
  final bool semantic;
  final int elapsedMicros;
  final SemanticEngine engine;
}

class _SongVector {
  const _SongVector(this.number, this.vector);

  final int number;
  final Float32List vector;
}

class SongRepository {
  SongRepository(
    this._database, {
    this.locale = 'ru',
    QueryEncoder? queryEncoder,
  }) : _queryEncoder = queryEncoder {
    _database.db.execute(
      'CREATE TEMP TABLE IF NOT EXISTS q_terms (term TEXT PRIMARY KEY, w REAL NOT NULL)',
    );
  }

  final AppDatabase _database;

  /// Interface language used for translated titles and lyrics.  Only the
  /// locales that actually have a translation table are accepted.
  final String locale;
  final QueryEncoder? _queryEncoder;
  List<_SongVector>? _songVectors;

  Database get _db => _database.db;

  static const Set<String> _contentLocales = {'ru', 'en', 'zh'};

  String get _contentLocale =>
      _contentLocales.contains(locale) ? locale : 'ru';

  String get _summaryColumns => '''
    s.number, s.idx,
    COALESCE(
      (SELECT tr.title FROM song_translation tr
        WHERE tr.song_id = s.number AND tr.locale = '$_contentLocale'),
      s.title
    ) AS title,
    s.song_key, s.tempo, s.chords,
    s.book_id AS book_id,
    (SELECT b.title FROM book b WHERE b.id = s.book_id) AS book_title,
    (SELECT GROUP_CONCAT(t.title, '|')
       FROM song_tag st JOIN tag t ON t.id = st.tag_id
      WHERE st.song_id = s.number) AS tags,
    EXISTS(SELECT 1 FROM favorite f WHERE f.song_id = s.number) AS fav
  ''';

  List<SongSummary> _mapSummaries(ResultSet rows) => rows
      .map(
        (row) => SongSummary(
          number: row['number'] as int,
          idx: row['idx'] as String,
          title: row['title'] as String,
          key: row['song_key'] as String,
          tempo: row['tempo'] as int,
          tags: (row['tags'] as String?)?.split('|') ?? const [],
          isFavorite: (row['fav'] as int? ?? 0) == 1,
          bookId: row['book_id'] as int?,
          bookTitle: row['book_title'] as String?,
        ),
      )
      .toList();

  Future<List<BookSummary>> books() async {
    final rows = _db.select('''
      SELECT b.id, b.title, b.prefix, b.language,
             (SELECT COUNT(*) FROM song s WHERE s.book_id = b.id) AS cnt
      FROM book b
      ORDER BY b.sort_order, b.id
    ''');
    return rows
        .map(
          (row) => BookSummary(
            id: row['id'] as int,
            title: row['title'] as String,
            prefix: row['prefix'] as String,
            language: (row['language'] as String?) ?? 'ru',
            songCount: row['cnt'] as int,
          ),
        )
        .toList();
  }

  Future<List<SongSummary>> all({int? bookId}) async {
    final rows = _db.select('''
      SELECT $_summaryColumns
      FROM song s
      WHERE (? IS NULL OR s.book_id = ?)
      ORDER BY s.number
    ''', [bookId, bookId]);
    return _mapSummaries(rows);
  }

  Future<SongSummary?> summary(int number) async {
    final rows = _db.select('''
      SELECT $_summaryColumns FROM song s WHERE s.number = ?
    ''', [number]);
    return rows.isEmpty ? null : _mapSummaries(rows).first;
  }

  Future<SongDetail?> detail(int number) async {
    final summaryRow = await summary(number);
    if (summaryRow == null) return null;

    final songRows = _db.select(
      'SELECT chords, meter, language, audio, sheet, credit '
      'FROM song WHERE number = ?',
      [number],
    );
    final songRow = songRows.first;

    final stanzaRows = _db.select(
      'SELECT type, text FROM stanza WHERE song_id = ? ORDER BY position',
      [number],
    );
    final originalStanzas = stanzaRows
        .map((row) => Stanza(
              type: row['type'] as String,
              text: row['text'] as String,
            ))
        .toList();

    var stanzas = originalStanzas;
    var translated = false;
    final language = songRow['language'] as String? ?? 'ru';
    if (language != _contentLocale) {
      final translationRows = _db.select(
        'SELECT body FROM song_translation WHERE song_id = ? AND locale = ?',
        [number, _contentLocale],
      );
      if (translationRows.isNotEmpty) {
        try {
          final decoded =
              jsonDecode(translationRows.first['body'] as String) as List;
          if (decoded.length == originalStanzas.length) {
            stanzas = [
              for (var i = 0; i < originalStanzas.length; i++)
                Stanza(
                  type: originalStanzas[i].type,
                  text: decoded[i].toString(),
                ),
            ];
            translated = true;
          }
        } on Object {
          // A malformed translation must never hide the original lyrics.
        }
      }
    }

    return SongDetail(
      summary: summaryRow,
      stanzas: stanzas,
      chords: parseChords(songRow['chords'] as String?),
      meter: songRow['meter'] as String? ?? '4/4',
      language: language,
      audioAsset: songRow['audio'] as String?,
      sheetAsset: songRow['sheet'] as String?,
      credit: songRow['credit'] as String?,
      translated: translated,
    );
  }

  Future<List<String>> tags({int? bookId}) async {
    final rows = _db.select('''
      SELECT DISTINCT t.title
      FROM tag t
      JOIN song_tag st ON st.tag_id = t.id
      JOIN song s ON s.number = st.song_id
      WHERE (? IS NULL OR s.book_id = ?)
      ORDER BY t.title
    ''', [bookId, bookId]);
    return rows.map((row) => row['title'] as String).toList();
  }

  Future<List<SongSummary>> _summariesByLabelNumber(int number) async {
    final rows = _db.select('''
      SELECT $_summaryColumns
      FROM song s
      WHERE CAST(substr(s.idx, instr(s.idx, '-') + 1) AS INTEGER) = ?
      ORDER BY s.number
    ''', [number]);
    return _mapSummaries(rows);
  }

  Future<List<SongSummary>> byTag(String tag) async {
    final rows = _db.select('''
      SELECT $_summaryColumns
      FROM song s
      JOIN song_tag st ON st.song_id = s.number
      JOIN tag t ON t.id = st.tag_id
      WHERE t.title = ?
      ORDER BY s.number
    ''', [tag]);
    return _mapSummaries(rows);
  }

  /// Hybrid search: FTS5 (lexical) + TF-IDF + dense rubert-tiny2 embeddings.
  Future<SearchOutcome> search(String query, {bool semantic = true}) async {
    final watch = Stopwatch()..start();

    // Search by song number is the fastest path and must not depend on terms.
    // A printed number can repeat across hymn books, so return every match.
    final numberQuery = int.tryParse(query.trim());
    if (numberQuery != null) {
      final byLabel = await _summariesByLabelNumber(numberQuery);
      if (byLabel.isNotEmpty) {
        return SearchOutcome(
          items: byLabel.map((song) => song.copyWith(score: 1)).toList(),
          terms: ['№$numberQuery'],
          semantic: semantic,
          elapsedMicros: watch.elapsedMicroseconds,
        );
      }
      // Fall back to the internal id for deep links and older databases.
      final byNumber = await summary(numberQuery);
      if (byNumber != null) {
        return SearchOutcome(
          items: [byNumber.copyWith(score: 1)],
          terms: ['№$numberQuery'],
          semantic: semantic,
          elapsedMicros: watch.elapsedMicroseconds,
        );
      }
    }

    final terms = searchTerms(query);
    final ftsScores = _ftsScores(terms);
    final tfidfScores =
        semantic && terms.isNotEmpty ? _vectorScores(terms) : const <int, double>{};

    var engine = SemanticEngine.none;
    var denseScores = const <int, double>{};
    if (semantic && terms.isNotEmpty && _queryEncoder != null) {
      final queryVector = await _queryEncoder.embedQuery(semanticQuery(query));
      if (queryVector != null && queryVector.isNotEmpty) {
        denseScores = _denseScores(queryVector);
        if (denseScores.isNotEmpty) engine = SemanticEngine.onnx;
      }
    }
    if (engine == SemanticEngine.none && tfidfScores.isNotEmpty) {
      engine = SemanticEngine.tfidf;
    }

    final ids = <int>{
      ...ftsScores.keys,
      ...tfidfScores.keys,
      ...denseScores.keys,
    }.toList();
    if (ids.isEmpty) {
      return SearchOutcome(
        items: const [],
        terms: terms,
        semantic: semantic,
        engine: engine,
        elapsedMicros: watch.elapsedMicroseconds,
      );
    }

    final summaries = _summariesByIds(ids);
    final ranked = <SongSummary>[];
    final denseMean = denseScores.isEmpty
        ? 0.0
        : denseScores.values.reduce((a, b) => a + b) / denseScores.length;

    for (final song in summaries) {
      final lexical = ftsScores[song.number] ?? 0;
      final sparse = tfidfScores[song.number] ?? 0;
      final dense = _calibratedDense(denseScores[song.number] ?? 0, denseMean);

      final score = switch (engine) {
        SemanticEngine.onnx => 0.55 * dense + 0.25 * sparse + 0.20 * lexical,
        SemanticEngine.tfidf => 0.6 * sparse + 0.4 * lexical,
        SemanticEngine.none => lexical,
      };
      ranked.add(song.copyWith(score: score));
    }

    ranked.sort((a, b) => (b.score ?? 0).compareTo(a.score ?? 0));

    return SearchOutcome(
      items: ranked.take(60).toList(),
      terms: terms,
      semantic: semantic,
      engine: engine,
      elapsedMicros: watch.elapsedMicroseconds,
    );
  }

  /// Removes the shared "Christian song" baseline and maps the rest to 0..1.
  ///
  /// Query-to-song cosines sit around 0.4 while song-to-song cosines are ~0.75,
  /// so an absolute threshold would mark every song as relevant. Subtracting
  /// the per-query mean keeps the ranking meaningful.
  double _calibratedDense(double cosine, double mean) {
    const span = 0.20;
    return ((cosine - mean) / span).clamp(0.0, 1.0);
  }

  Map<int, double> _denseScores(Float32List queryVector) {
    final vectors = _loadSongVectors();
    if (vectors.isEmpty) return const {};
    final result = <int, double>{};
    for (final item in vectors) {
      result[item.number] = cosineSimilarity(queryVector, item.vector);
    }
    return result;
  }

  List<_SongVector> _loadSongVectors() {
    final cached = _songVectors;
    if (cached != null) return cached;

    final ResultSet rows;
    try {
      rows = _db.select('SELECT song_id, dim, vector FROM song_embedding');
    } on SqliteException {
      return _songVectors = const [];
    }

    final vectors = <_SongVector>[];
    for (final row in rows) {
      final blob = row['vector'];
      if (blob is! Uint8List) continue;
      final dim = row['dim'] as int;
      final vector = float32FromBlob(blob);
      if (vector.length != dim || vector.isEmpty) continue;
      vectors.add(_SongVector(row['song_id'] as int, vector));
    }
    return _songVectors = vectors;
  }

  Map<int, double> _ftsScores(List<String> terms) {
    final match = buildFtsQuery(terms);
    if (match.isEmpty) return const {};

    final ResultSet rows;
    try {
      rows = _db.select(
        'SELECT rowid AS id FROM song_fts WHERE song_fts MATCH ? ORDER BY rank LIMIT 80',
        [match],
      );
    } on SqliteException {
      return const {};
    }

    final result = <int, double>{};
    for (var i = 0; i < rows.length; i++) {
      final id = rows[i]['id'] as int;
      result[id] = 1.0 - (i / math.max(rows.length, 60));
    }
    return result;
  }

  Map<int, double> _vectorScores(List<String> terms) {
    _db.execute('DELETE FROM q_terms');

    var queryNormSquared = 0.0;
    for (final term in terms.toSet()) {
      final idfRows = _db.select('SELECT idf FROM term_idf WHERE term = ?', [term]);
      final weight = idfRows.isEmpty ? 1.0 : idfRows.first['idf'] as double;
      _db.execute('INSERT INTO q_terms(term, w) VALUES (?, ?)', [term, weight]);
      queryNormSquared += weight * weight;
    }

    final queryNorm = math.sqrt(queryNormSquared);
    if (queryNorm == 0) return const {};

    final rows = _db.select('''
      SELECT st.song_id AS id,
             SUM(st.weight * qt.w) AS dot,
             sn.norm AS norm
      FROM song_term st
      JOIN q_terms qt ON qt.term = st.term
      JOIN song_norm sn ON sn.song_id = st.song_id
      GROUP BY st.song_id
      ORDER BY dot DESC
      LIMIT 80
    ''');

    final result = <int, double>{};
    for (final row in rows) {
      final dot = (row['dot'] as num).toDouble();
      final norm = (row['norm'] as num?)?.toDouble() ?? 1.0;
      result[row['id'] as int] = dot / (queryNorm * norm);
    }
    return result;
  }

  List<SongSummary> _summariesByIds(List<int> ids) {
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = _db.select('''
      SELECT $_summaryColumns
      FROM song s
      WHERE s.number IN ($placeholders)
    ''', ids);
    return _mapSummaries(rows);
  }

  Future<List<SongSummary>> recent({int limit = 20}) async {
    final rows = _db.select('''
      SELECT $_summaryColumns
      FROM song s
      ORDER BY s.number
      LIMIT ?
    ''', [limit]);
    return _mapSummaries(rows);
  }

  Future<Map<String, int>> stats() async {
    int count(String table) =>
        _db.select('SELECT COUNT(*) AS c FROM $table').first['c'] as int;
    return {
      'books': count('book'),
      'songs': count('song'),
      'stanzas': count('stanza'),
      'tags': count('tag'),
      'favorites': count('favorite'),
    };
  }
}
