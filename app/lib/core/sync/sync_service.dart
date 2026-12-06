import 'dart:convert';

import '../api/api_client.dart';
import '../db/app_database.dart';

class SyncSummary {
  const SyncSummary({
    required this.favoritesPushed,
    required this.collectionsPushed,
    required this.submissionsPushed,
    required this.favoritesPulled,
    required this.collectionsPulled,
  });

  final int favoritesPushed;
  final int collectionsPushed;
  final int submissionsPushed;
  final int favoritesPulled;
  final int collectionsPulled;

  int get total =>
      favoritesPushed +
      collectionsPushed +
      submissionsPushed +
      favoritesPulled +
      collectionsPulled;

  String get message {
    if (total == 0) return 'Всё уже синхронизировано.';
    final parts = <String>[
      if (favoritesPushed > 0) 'избранное ↑$favoritesPushed',
      if (collectionsPushed > 0) 'подборки ↑$collectionsPushed',
      if (submissionsPushed > 0) 'заявки ↑$submissionsPushed',
      if (favoritesPulled > 0) 'избранное ↓$favoritesPulled',
      if (collectionsPulled > 0) 'подборки ↓$collectionsPulled',
    ];
    return 'Синхронизировано: ${parts.join(', ')}.';
  }
}

/// Two-way, additive sync with the optional server.
///
/// Local data is always the source of truth for this device: favourites and
/// collections are pushed, then new remote rows are pulled in. Deletions are
/// not propagated yet (see docs/architecture.md) — that needs an outbox with
/// tombstones, planned for v1.0.
class SyncService {
  SyncService(this._database, this._client, {required this.deviceId});

  final AppDatabase _database;
  final ApiClient _client;
  final String deviceId;

  Future<SyncSummary> run() async {
    if (_client.token == null) {
      await _client.signInAnonymously(deviceId);
    }

    final favoritesPushed = await _pushFavorites();
    final collectionsPushed = await _pushCollections();
    final submissionsPushed = await _pushSubmissions();

    final favoritesBefore = _count('favorite');
    final collectionsBefore = _count('collection');
    await _pull();
    await _refreshSubmissionStatuses();

    final favoritesPulled = _count('favorite') - favoritesBefore;
    final collectionsPulled = _count('collection') - collectionsBefore;

    await _setMeta('last_sync', DateTime.now().toIso8601String());
    await _setMeta('last_sync_user', _client.userId ?? '');

    return SyncSummary(
      favoritesPushed: favoritesPushed,
      collectionsPushed: collectionsPushed,
      submissionsPushed: submissionsPushed,
      favoritesPulled: favoritesPulled,
      collectionsPulled: collectionsPulled,
    );
  }

  Future<int> _pushFavorites() async {
    // The API accepts favourites idempotently.  Remember what has already
    // been sent so the summary reports only genuinely new uploads instead of
    // claiming the whole collection is pushed on every sync.
    final pushedIds = _pushedFavoriteIds();
    final rows =
        _database.db.select('SELECT song_id FROM favorite ORDER BY created_at');
    var pushed = 0;
    for (final row in rows) {
      final songId = row['song_id'] as int;
      await _client.addFavorite(songId);
      if (pushedIds.add(songId)) pushed++;
    }
    if (rows.isNotEmpty) {
      await _setMeta(
          'favorites_pushed', jsonEncode(pushedIds.toList()..sort()));
    }
    return pushed;
  }

  Set<int> _pushedFavoriteIds() {
    final raw = _database.meta('favorites_pushed');
    if (raw == null || raw.isEmpty) return <int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.whereType<int>().toSet();
    } on FormatException {
      // Ignore a corrupt cursor and start over.
    }
    return <int>{};
  }

  Future<int> _pushCollections() async {
    final rows = _database.db.select(
      'SELECT id, title FROM collection WHERE remote_id IS NULL ORDER BY id',
    );

    for (final row in rows) {
      final localId = row['id'] as int;
      final items = _database.db.select(
        'SELECT song_id, position, key_override FROM collection_item '
        'WHERE collection_id = ? ORDER BY position',
        [localId],
      );
      final remoteId = await _client.createCollection(
        title: row['title'] as String,
        items: items
            .map(
              (item) => <String, Object?>{
                'songId': item['song_id'],
                'position': item['position'],
                'key': item['key_override'],
              },
            )
            .toList(),
      );
      if (remoteId.isNotEmpty) {
        _database.db.execute(
          'UPDATE collection SET remote_id = ? WHERE id = ?',
          [remoteId, localId],
        );
      }
    }
    return rows.length;
  }

  Future<int> _pushSubmissions() async {
    final rows = _database.db.select(
      "SELECT id, type, payload FROM submission WHERE status = 'queued' ORDER BY created_at",
    );

    var pushed = 0;
    for (final row in rows) {
      final localId = row['id'] as int;
      Map<String, dynamic> payload = const {};
      try {
        final decoded = jsonDecode(row['payload'] as String);
        if (decoded is Map<String, dynamic>) payload = decoded;
      } on FormatException {
        continue;
      }

      final remoteId = await _client.submit(
        type: row['type'] as String,
        payload: payload,
      );
      _database.db.execute(
        "UPDATE submission SET status = 'pending', remote_id = ?, updated_at = ? WHERE id = ?",
        [remoteId, DateTime.now().millisecondsSinceEpoch, localId],
      );
      pushed++;
    }
    return pushed;
  }

  Future<void> _pull() async {
    final data = await _client.sync();
    if (data == null) return;

    final pulledFavorites = <int>{};
    final favorites = data['favorites'];
    if (favorites is List) {
      for (final item in favorites.whereType<Map>()) {
        final songId = item['song_id'];
        if (songId is! int) continue;
        if (!_songExists(songId)) continue;
        _database.db.execute(
          'INSERT OR IGNORE INTO favorite(song_id, created_at) VALUES (?, ?)',
          [
            songId,
            item['created_at'] ?? DateTime.now().millisecondsSinceEpoch ~/ 1000
          ],
        );
        pulledFavorites.add(songId);
      }
    }
    if (pulledFavorites.isNotEmpty) {
      // Remote favourites came from the server, so they must not be reported
      // as local uploads on the next sync.
      final pushedIds = _pushedFavoriteIds()..addAll(pulledFavorites);
      await _setMeta(
          'favorites_pushed', jsonEncode(pushedIds.toList()..sort()));
    }

    final collections = data['collections'];
    final items = data['collectionItems'];
    if (collections is List) {
      for (final item in collections.whereType<Map>()) {
        final remoteId = item['id'];
        if (remoteId is! String || remoteId.isEmpty) continue;
        final existing = _database.db.select(
          'SELECT id FROM collection WHERE remote_id = ?',
          [remoteId],
        );
        final localId = existing.isNotEmpty
            ? existing.first['id'] as int
            : _insertRemoteCollection(item, remoteId);

        if (items is List) {
          for (final entry in items.whereType<Map>()) {
            if (entry['collection_id'] != remoteId) continue;
            final songId = entry['song_id'];
            if (songId is! int || !_songExists(songId)) continue;
            _database.db.execute(
              'INSERT OR IGNORE INTO collection_item'
              '(collection_id, song_id, position, key_override) VALUES (?, ?, ?, ?)',
              [
                localId,
                songId,
                entry['position'] ?? 1,
                entry['key_override'],
              ],
            );
          }
        }
      }
    }
  }

  int _insertRemoteCollection(Map<dynamic, dynamic> item, String remoteId) {
    _database.db.execute(
      'INSERT INTO collection(title, is_public, share_slug, remote_id) VALUES (?, ?, ?, ?)',
      [
        (item['title'] as String?)?.trim().isNotEmpty == true
            ? item['title'] as String
            : 'Подборка',
        item['is_public'] ?? 0,
        item['share_slug'],
        remoteId,
      ],
    );
    return _database.db.lastInsertRowId;
  }

  Future<void> _refreshSubmissionStatuses() async {
    final List<Map<String, dynamic>> remote;
    try {
      remote = await _client.mySubmissions();
    } on Exception {
      // A timeout or dropped connection must not discard the data that was
      // already pushed successfully in this run.
      return;
    }

    for (final item in remote) {
      final remoteId = item['id'];
      if (remoteId is! String) continue;
      _database.db.execute(
        'UPDATE submission SET status = ?, moderator_comment = ?, updated_at = ? '
        'WHERE remote_id = ?',
        [
          item['status'] ?? 'pending',
          item['moderator_comment'],
          DateTime.now().millisecondsSinceEpoch,
          remoteId,
        ],
      );
    }
  }

  bool _songExists(int number) => _database.db
      .select('SELECT 1 FROM song WHERE number = ?', [number]).isNotEmpty;

  int _count(String table) =>
      _database.db.select('SELECT COUNT(*) AS c FROM $table').first['c'] as int;

  Future<void> _setMeta(String key, String value) async {
    _database.db.execute(
      'INSERT OR REPLACE INTO meta(key, value) VALUES (?, ?)',
      [key, value],
    );
  }
}
