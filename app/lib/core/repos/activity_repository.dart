/// Per-user activity that is kept across content updates: recently opened
/// songs, personal notes, key/tempo overrides and performance history.
library;

import '../db/app_database.dart';
import '../models/song.dart';

class ActivityRepository {
  ActivityRepository(this._database, {this.locale = 'ru'});

  final AppDatabase _database;
  final String locale;

  String get _contentLocale =>
      const {'ru', 'en', 'zh'}.contains(locale) ? locale : 'ru';

  String get _summaryColumns => '''
    s.number, s.idx,
    COALESCE(
      (SELECT tr.title FROM song_translation tr
        WHERE tr.song_id = s.number AND tr.locale = '$_contentLocale'),
      s.title
    ) AS title,
    s.song_key, s.tempo,
    s.book_id AS book_id,
    (SELECT b.title FROM book b WHERE b.id = s.book_id) AS book_title,
    (SELECT GROUP_CONCAT(t.title, '|')
       FROM song_tag st JOIN tag t ON t.id = st.tag_id
      WHERE st.song_id = s.number) AS tags,
    EXISTS(SELECT 1 FROM favorite f WHERE f.song_id = s.number) AS fav
  ''';

  List<SongSummary> _summaries(List<Map<String, Object?>> rows) => rows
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

  Future<List<SongSummary>> recent({int limit = 30}) async {
    final rows = _database.db.select('''
      SELECT $_summaryColumns
      FROM recent_song r
      JOIN song s ON s.number = r.song_id
      ORDER BY r.opened_at DESC
      LIMIT ?
    ''', [limit]);
    return _summaries(rows);
  }

  Future<void> touchRecent(int songId) async {
    _database.db.execute(
      'INSERT OR REPLACE INTO recent_song(song_id, opened_at) VALUES (?, ?)',
      [songId, DateTime.now().millisecondsSinceEpoch],
    );
    // Keep the table tiny; it is only a convenience list.
    _database.db.execute('''
      DELETE FROM recent_song WHERE song_id NOT IN (
        SELECT song_id FROM recent_song ORDER BY opened_at DESC LIMIT 60
      )
    ''');
  }

  Future<void> clearRecent() async {
    _database.db.execute('DELETE FROM recent_song');
  }

  Future<String?> note(int songId) async {
    final rows = _database.db
        .select('SELECT text FROM note WHERE song_id = ?', [songId]);
    return rows.isEmpty ? null : rows.first['text'] as String?;
  }

  Future<void> saveNote(int songId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _database.db.execute('DELETE FROM note WHERE song_id = ?', [songId]);
      return;
    }
    _database.db.execute(
      'INSERT OR REPLACE INTO note(song_id, text, updated_at) VALUES (?, ?, ?)',
      [songId, trimmed, DateTime.now().millisecondsSinceEpoch],
    );
  }

  Future<SongOverride?> override(int songId) async {
    final rows = _database.db.select(
      'SELECT key_override, tempo_override FROM song_override WHERE song_id = ?',
      [songId],
    );
    if (rows.isEmpty) return null;
    return SongOverride(
      key: rows.first['key_override'] as String?,
      tempo: rows.first['tempo_override'] as int?,
    );
  }

  Future<void> saveOverride(int songId, {String? key, int? tempo}) async {
    if (key == null && tempo == null) {
      _database.db
          .execute('DELETE FROM song_override WHERE song_id = ?', [songId]);
      return;
    }
    _database.db.execute(
      'INSERT OR REPLACE INTO song_override'
      '(song_id, key_override, tempo_override, updated_at) VALUES (?, ?, ?, ?)',
      [songId, key, tempo, DateTime.now().millisecondsSinceEpoch],
    );
  }

  Future<List<PerformanceRecord>> performances(int songId) async {
    final rows = _database.db.select('''
      SELECT id, performed_at, song_key, tempo
      FROM performance
      WHERE song_id = ?
      ORDER BY performed_at DESC
      LIMIT 50
    ''', [songId]);
    return rows
        .map(
          (row) => PerformanceRecord(
            id: row['id'] as int,
            performedAt: DateTime.fromMillisecondsSinceEpoch(
              row['performed_at'] as int,
            ),
            key: row['song_key'] as String,
            tempo: row['tempo'] as int,
          ),
        )
        .toList();
  }

  Future<void> addPerformance(
    int songId, {
    required String key,
    required int tempo,
  }) async {
    _database.db.execute(
      'INSERT INTO performance(song_id, performed_at, song_key, tempo) '
      'VALUES (?, ?, ?, ?)',
      [songId, DateTime.now().millisecondsSinceEpoch, key, tempo],
    );
  }

  Future<List<SheetNote>> downloadedNotes(String prefix, String idx) async {
    final rows = _database.db.select(
      'SELECT title, path FROM downloaded_note '
      'WHERE book_prefix = ? AND idx = ? ORDER BY position',
      [prefix.toUpperCase(), idx],
    );
    return rows
        .map(
          (row) => SheetNote(
            title: row['title'] as String,
            filePath: row['path'] as String,
          ),
        )
        .toList();
  }

  Future<int> downloadedPackSongs(String prefix) async {
    final rows = _database.db.select(
      'SELECT COUNT(DISTINCT idx) AS c FROM downloaded_note WHERE book_prefix = ?',
      [prefix.toUpperCase()],
    );
    return rows.first['c'] as int;
  }
}
