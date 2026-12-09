/// Favorites storage.
library;

import '../db/app_database.dart';
import '../models/song.dart';

class FavoriteRepository {
  FavoriteRepository(this._database, {this.locale = 'ru'});

  final AppDatabase _database;
  final String locale;

  String get _contentLocale =>
      const {'ru', 'en', 'zh'}.contains(locale) ? locale : 'ru';

  Future<List<SongSummary>> list() async {
    final rows = _database.db.select('''
      SELECT s.number, s.idx,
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
             1 AS fav
      FROM favorite f
      JOIN song s ON s.number = f.song_id
      ORDER BY f.created_at DESC
    ''');

    return rows
        .map(
          (row) => SongSummary(
            number: row['number'] as int,
            idx: row['idx'] as String,
            title: row['title'] as String,
            key: row['song_key'] as String,
            tempo: row['tempo'] as int,
            tags: (row['tags'] as String?)?.split('|') ?? const [],
            isFavorite: true,
            bookId: row['book_id'] as int?,
            bookTitle: row['book_title'] as String?,
          ),
        )
        .toList();
  }

  Future<bool> isFavorite(int songNumber) async {
    final rows = _database.db.select(
      'SELECT 1 FROM favorite WHERE song_id = ?',
      [songNumber],
    );
    return rows.isNotEmpty;
  }

  Future<void> toggle(int songNumber) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (await isFavorite(songNumber)) {
      _database.db.execute('DELETE FROM favorite WHERE song_id = ?', [songNumber]);
    } else {
      _database.db.execute(
        'INSERT OR REPLACE INTO favorite(song_id, created_at) VALUES (?, ?)',
        [songNumber, now],
      );
    }
  }

  Future<int> count() async {
    final rows = _database.db.select('SELECT COUNT(*) AS c FROM favorite');
    return rows.first['c'] as int;
  }
}
