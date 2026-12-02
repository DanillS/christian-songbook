/// Personal setlists (collections of songs with an order).
library;

import '../db/app_database.dart';
import '../models/song.dart';

class SetlistRepository {
  SetlistRepository(this._database);

  final AppDatabase _database;

  Future<List<SetlistSummary>> all() async {
    final rows = _database.db.select('''
      SELECT c.id, c.title, c.is_public,
             (SELECT COUNT(*) FROM collection_item ci WHERE ci.collection_id = c.id) AS cnt
      FROM collection c
      ORDER BY c.id DESC
    ''');

    return rows
        .map(
          (row) => SetlistSummary(
            id: row['id'] as int,
            title: row['title'] as String,
            count: row['cnt'] as int,
            isPublic: (row['is_public'] as int? ?? 0) == 1,
          ),
        )
        .toList();
  }

  Future<int> create(String title) async {
    _database.db.execute('INSERT INTO collection(title) VALUES (?)', [title]);
    return _database.db.lastInsertRowId;
  }

  Future<void> delete(int id) async {
    _database.db.execute('DELETE FROM collection WHERE id = ?', [id]);
  }

  Future<List<SetlistItem>> items(int collectionId) async {
    final rows = _database.db.select('''
      SELECT ci.song_id, ci.position, COALESCE(ci.key_override, s.song_key) AS song_key, s.title
      FROM collection_item ci
      JOIN song s ON s.number = ci.song_id
      WHERE ci.collection_id = ?
      ORDER BY ci.position
    ''', [collectionId]);

    return rows
        .map(
          (row) => SetlistItem(
            songNumber: row['song_id'] as int,
            title: row['title'] as String,
            key: row['song_key'] as String,
            position: row['position'] as int,
          ),
        )
        .toList();
  }

  Future<void> addSong(int collectionId, int songNumber) async {
    final rows = _database.db.select(
      'SELECT COALESCE(MAX(position), 0) + 1 AS next FROM collection_item WHERE collection_id = ?',
      [collectionId],
    );
    final next = rows.first['next'] as int? ?? 1;
    _database.db.execute(
      'INSERT OR IGNORE INTO collection_item(collection_id, song_id, position) VALUES (?, ?, ?)',
      [collectionId, songNumber, next],
    );
  }

  Future<void> removeSong(int collectionId, int songNumber) async {
    _database.db.execute(
      'DELETE FROM collection_item WHERE collection_id = ? AND song_id = ?',
      [collectionId, songNumber],
    );
  }

  Future<void> rename(int collectionId, String title) async {
    _database.db.execute('UPDATE collection SET title = ? WHERE id = ?', [title, collectionId]);
  }
}
