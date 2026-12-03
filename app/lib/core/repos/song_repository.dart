/// Read/write access to songs, search and tags.
library;

import 'dart:math' as math;

import 'package:sqlite3/sqlite3.dart';

import '../db/app_database.dart';
import '../models/song.dart';
import '../search/text.dart';

class SearchOutcome {
  const SearchOutcome({
    required this.items,
    required this.terms,
    required this.semantic,
    required this.elapsedMicros,
  });

  final List<SongSummary> items;
  final List<String> terms;
  final bool semantic;
  final int elapsedMicros;
}

class SongRepository {
  SongRepository(this._database) {
    _database.db.execute(
      'CREATE TEMP TABLE IF NOT EXISTS q_terms (term TEXT PRIMARY KEY, w REAL NOT NULL)',
    );
  }

  final AppDatabase _database;

  Database get _db => _database.db;

  static const String _summaryColumns = '''
    s.number, s.idx, s.title, s.song_key, s.tempo, s.chords,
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
        ),
      )
      .toList();

  Future<List<SongSummary>> all() async {
    final rows = _db.select('''
      SELECT $_summaryColumns
      FROM song s
      ORDER BY s.number
    ''');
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
      'SELECT chords, meter, language, audio FROM song WHERE number = ?',
      [number],
    );
    final songRow = songRows.first;

    final stanzaRows = _db.select(
      'SELECT type, text FROM stanza WHERE song_id = ? ORDER BY position',
      [number],
    );

    return SongDetail(
      summary: summaryRow,
      stanzas: stanzaRows
          .map((row) => Stanza(
                type: row['type'] as String,
                text: row['text'] as String,
              ))
          .toList(),
      chords: parseChords(songRow['chords'] as String?),
      meter: songRow['meter'] as String? ?? '4/4',
      language: songRow['language'] as String? ?? 'ru',
      audioAsset: songRow['audio'] as String?,
    );
  }

  Future<List<String>> tags() async {
    final rows = _db.select('SELECT title FROM tag ORDER BY title');
    return rows.map((row) => row['title'] as String).toList();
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

  /// Hybrid search: FTS5 (lexical) + TF-IDF cosine (semantic-ish), merged.
  Future<SearchOutcome> search(String query, {bool semantic = true}) async {
    final watch = Stopwatch()..start();

    // Search by song number is the fastest path and must not depend on terms.
    final numberQuery = int.tryParse(query.trim());
    if (numberQuery != null) {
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

    final terms = tokenize(query);
    if (terms.isEmpty) {
      return SearchOutcome(
        items: const [],
        terms: terms,
        semantic: semantic,
        elapsedMicros: watch.elapsedMicroseconds,
      );
    }

    final ftsScores = _ftsScores(terms);
    final vectorScores = semantic ? _vectorScores(terms) : const <int, double>{};

    final ids = <int>{...ftsScores.keys, ...vectorScores.keys}.toList();
    if (ids.isEmpty) {
      return SearchOutcome(
        items: const [],
        terms: terms,
        semantic: semantic,
        elapsedMicros: watch.elapsedMicroseconds,
      );
    }

    final summaries = _summariesByIds(ids);
    final ranked = <SongSummary>[];

    for (final song in summaries) {
      final lexical = ftsScores[song.number] ?? 0;
      final cosine = vectorScores[song.number] ?? 0;
      final score = semantic ? 0.6 * cosine + 0.4 * lexical : lexical;
      ranked.add(song.copyWith(score: score));
    }

    ranked.sort((a, b) => (b.score ?? 0).compareTo(a.score ?? 0));

    return SearchOutcome(
      items: ranked.take(60).toList(),
      terms: terms,
      semantic: semantic,
      elapsedMicros: watch.elapsedMicroseconds,
    );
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
      'songs': count('song'),
      'stanzas': count('stanza'),
      'tags': count('tag'),
      'favorites': count('favorite'),
    };
  }
}
