/// Offline SQLite database: copies the shipped seed on first launch.
library;

import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'schema.dart';

class AppDatabase {
  AppDatabase._(this.db, this.path);

  final Database db;
  final String path;

  static const String seedAsset = 'assets/seed/songs.sqlite';
  static const String packAsset = 'assets/seed/pack.json';
  static const String _fileName = 'songbook.sqlite';

  /// Opens (and seeds on first run) the app database.
  ///
  /// Content (songs, stanzas, search index) is refreshed from the bundled seed
  /// whenever the pack version changes; user data (favourites, collections,
  /// submissions, notes) is kept.
  static Future<AppDatabase> open() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, _fileName));

    // A brand new install starts from the bundled seed, so its content is
    // already current.  Copying and re-importing it again would need another
    // 50+ MB of free space and add several seconds to the first launch.
    var freshInstall = !await file.exists();
    if (freshInstall) {
      await _copySeed(file);
    }

    AppDatabase? database;
    Object? openError;
    try {
      database = openFile(file);
    } on Object catch (error) {
      openError = error;
    }

    if (database == null) {
      // The database file exists but cannot be opened.  Only replace it when it
      // is structurally broken (an interrupted copy); a transient I/O or
      // out-of-space error must not destroy the user's favourites and notes.
      if (!freshInstall && !_isCorruption(openError)) {
        throw openError!;
      }
      await _deleteQuietly(file);
      await _copySeed(file);
      freshInstall = true;
      try {
        database = openFile(file);
      } on Object catch (error) {
        throw StateError(
          'Cannot open the songbook database at ${file.path}: $error',
        );
      }
    } else if (!freshInstall && !isUsable(database.db)) {
      // Same idea for a file that opens but is truncated/malformed.
      database.close();
      await _deleteQuietly(file);
      await _copySeed(file);
      freshInstall = true;
      try {
        database = openFile(file);
      } on Object catch (error) {
        throw StateError(
          'Cannot open the songbook database at ${file.path}: $error',
        );
      }
    }

    String? version;
    try {
      final manifest = jsonDecode(await rootBundle.loadString(packAsset));
      if (manifest is Map && manifest['version'] is String) {
        version = manifest['version'] as String;
      }
    } on Object {
      version = null;
    }

    if (version != null &&
        version.isNotEmpty &&
        database.meta('content_version') != version) {
      if (freshInstall) {
        // The database we just copied is exactly the shipped seed.
        database._setMeta('content_version', version);
      } else {
        final seedFile = File(p.join(dir.path, 'seed_$version.sqlite'));
        try {
          if (!await seedFile.exists()) {
            await seedFile.writeAsBytes(await _seedBytes(), flush: true);
          }
          database.refreshContent(seedFile.path);
          database._setMeta('content_version', version);
          await _removeStaleSeedFiles(dir, keep: seedFile.path);
        } on Object catch (error, stack) {
          // Never block startup because a content update could not be applied
          // (for example, when the phone is almost out of free space).  The
          // previous content stays usable and the update is retried next time.
          developer.log(
            'Content refresh failed; keeping previous content',
            name: 'songbook.database',
            error: error,
            stackTrace: stack,
          );
          debugPrint(
            'songbook.database: content refresh to "$version" failed, '
            'keeping previous content: $error',
          );
          await _deleteSeedFile(seedFile);
          await _removeStaleSeedFiles(dir, keep: '');
        }
      }
    }

    return database;
  }

  static Future<void> _deleteSeedFile(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // Best effort: a failed refresh must not break startup.
    }
  }

  /// Removes seed copies from previous content versions.  They are only needed
  /// while `refreshContent` runs, so keeping them would waste storage forever.
  static Future<void> _removeStaleSeedFiles(
    Directory dir, {
    required String keep,
  }) async {
    try {
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (!name.startsWith('seed_') || !name.endsWith('.sqlite')) continue;
        if (entity.path == keep) continue;
        await entity.delete();
      }
    } on FileSystemException {
      // Cleanup is best-effort; an undeletable file must not break startup.
    }
  }

  static Future<List<int>> _seedBytes() async {
    final data = await rootBundle.load(seedAsset);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<void> _copySeed(File file) async {
    final bytes = await _seedBytes();
    try {
      await file.writeAsBytes(bytes, flush: true);
    } on Object {
      // A half-written database is worse than no database: drop it so the next
      // launch starts from a clean copy.
      await _deleteQuietly(file);
      rethrow;
    }
  }

  /// True when SQLite says the file itself is broken (as opposed to a disk
  /// that is full, read-only or temporarily unavailable).
  static bool _isCorruption(Object? error) {
    if (error is! SqliteException) return false;
    final message = error.message.toLowerCase();
    return message.contains('not a database') ||
        message.contains('malformed') ||
        message.contains('encrypted') ||
        message.contains('no such table');
  }

  /// Cheap sanity check used to spot a truncated or malformed database file.
  /// The bundled seed always has songs and stanzas; an empty or unreadable
  /// catalog means the file has to be restored.
  @visibleForTesting
  static bool isUsable(Database db) {
    try {
      final songs =
          db.select('SELECT COUNT(*) AS c FROM song').first['c'] as int;
      final stanzas =
          db.select('SELECT COUNT(*) AS c FROM stanza').first['c'] as int;
      return songs > 0 && stanzas > 0;
    } on SqliteException catch (error) {
      // Do not throw away a readable database just because the probe hit a
      // transient I/O error; only a broken file is restored from the seed.
      return !_isCorruption(error);
    } on Object {
      return true;
    }
  }

  static Future<void> _deleteQuietly(File file) async {
    for (final suffix in const ['', '-wal', '-shm']) {
      try {
        final target = File('${file.path}$suffix');
        if (await target.exists()) await target.delete();
      } on FileSystemException {
        // Best effort: a failed refresh must not break startup.
      }
    }
  }

  /// Opens an existing database file (used by tests and tools).
  static AppDatabase openFile(File file) {
    final db = sqlite3.open(file.path);
    try {
      db.execute('PRAGMA foreign_keys = ON;');
      db.execute('PRAGMA journal_mode = WAL;');
      _prepare(db);
    } on Object {
      db.dispose();
      rethrow;
    }
    return AppDatabase._(db, file.path);
  }

  /// In-memory database with the same schema (tests, previews).
  static AppDatabase inMemory() {
    final db = sqlite3.openInMemory();
    db.execute('PRAGMA foreign_keys = ON;');
    _prepare(db);
    return AppDatabase._(db, ':memory:');
  }

  /// Creates the content + user schema and applies additive migrations.
  static void _prepare(Database db) {
    for (final statement in kContentSchema) {
      db.execute(statement);
    }
    _migrate(db);
    for (final statement in kUserSchema) {
      db.execute(statement);
    }
  }

  /// Adds columns that appeared after the first release (SQLite has no
  /// `ADD COLUMN IF NOT EXISTS`, so check `table_info` first).
  static void _migrate(Database db) {
    const extraColumns = {
      'song': {
        'audio': 'TEXT',
        'sheet': 'TEXT',
        'credit': 'TEXT',
        'book_id': 'INTEGER',
      },
      'collection': {'remote_id': 'TEXT'},
      'submission': {'remote_id': 'TEXT'},
    };

    extraColumns.forEach((table, columns) {
      final existing = db.select('PRAGMA table_info($table)');
      if (existing.isEmpty) return;
      final names = existing.map((row) => row['name']).toSet();
      columns.forEach((name, type) {
        if (!names.contains(name)) {
          db.execute('ALTER TABLE $table ADD COLUMN $name $type');
        }
      });
    });

    // Dense semantic vectors live in the content pack; older databases simply
    // have no vectors and search falls back to TF-IDF.
    db.execute('''
      CREATE TABLE IF NOT EXISTS song_embedding (
        song_id INTEGER PRIMARY KEY REFERENCES song(id) ON DELETE CASCADE,
        dim     INTEGER NOT NULL,
        vector  BLOB    NOT NULL
      )
    ''');

    // Translations were removed together with the multilingual interface.
    // Dropping the table also frees the space used by the old offline packs.
    db.execute('DROP TABLE IF EXISTS song_translation');
  }

  /// Saves rows that point at songs missing from the new content pack.
  ///
  /// The app cannot display those songs any more, but a note or a setlist entry
  /// may still be valuable.  The backup is best-effort and never blocks a
  /// content update.
  void _backupRemovedUserData() {
    const tables = [
      'favorite',
      'collection_item',
      'note',
      'recent_song',
      'song_override',
      'performance',
    ];
    final removed = <String, List<Map<String, Object?>>>{};
    for (final table in tables) {
      final rows = db.select(
        'SELECT * FROM $table WHERE song_id NOT IN (SELECT id FROM song)',
      );
      if (rows.isNotEmpty) {
        removed[table] = [
          for (final row in rows) Map<String, Object?>.from(row),
        ];
      }
    }
    if (removed.isEmpty) return;
    try {
      final file = File('$path.removed-user-data.json');
      file.writeAsStringSync(
        jsonEncode({
          'created_at': DateTime.now().toIso8601String(),
          'tables': removed,
        }),
      );
      debugPrint(
        'songbook.database: saved user data for removed songs to ${file.path}',
      );
    } on Object catch (error) {
      debugPrint(
        'songbook.database: could not back up removed user data: $error',
      );
    }
  }

  /// Replaces content tables from the shipped seed, keeping user tables.
  void refreshContent(String seedPath) {
    db.execute('ATTACH DATABASE ? AS content_seed', [seedPath]);
    try {
      final seedHasEmbeddings = db
          .select(
            "SELECT 1 FROM content_seed.sqlite_master "
            "WHERE type = 'table' AND name = 'song_embedding'",
          )
          .isNotEmpty;
      final seedHasCredit = db
          .select('PRAGMA content_seed.table_info(song)')
          .any((row) => row['name'] == 'credit');
      final seedHasBookId = db
          .select('PRAGMA content_seed.table_info(song)')
          .any((row) => row['name'] == 'book_id');
      final seedHasBook = db
          .select(
            "SELECT 1 FROM content_seed.sqlite_master "
            "WHERE type = 'table' AND name = 'book'",
          )
          .isNotEmpty;

      db.execute('BEGIN IMMEDIATE');
      try {
        for (final table in const [
          'song_embedding',
          'song_tag',
          'song_term',
          'song_norm',
          'stanza',
          'song_fts',
          'song',
          'book',
          'tag',
          'term_idf',
        ]) {
          db.execute('DELETE FROM $table');
        }

        if (seedHasBook) {
          db.execute(
            'INSERT INTO book(id, title, prefix, language, description, sort_order) '
            'SELECT id, title, prefix, language, description, sort_order '
            'FROM content_seed.book',
          );
        }

        final songColumns = [
          'id',
          'idx',
          if (seedHasBookId) 'book_id',
          'number',
          'title',
          'title_norm',
          'song_key',
          'tempo',
          'meter',
          'chords',
          'audio',
          'sheet',
          if (seedHasCredit) 'credit',
          'language',
          'created_at',
          'updated_at',
          'revision',
        ].join(', ');
        db.execute(
          'INSERT INTO song($songColumns) SELECT $songColumns FROM content_seed.song',
        );
        if (seedHasEmbeddings) {
          db.execute(
            'INSERT INTO song_embedding(song_id, dim, vector) '
            'SELECT song_id, dim, vector FROM content_seed.song_embedding',
          );
        }
        db.execute(
          'INSERT INTO stanza(song_id, position, type, text) '
          'SELECT song_id, position, type, text FROM content_seed.stanza',
        );
        db.execute(
            'INSERT INTO tag(id, slug, title) SELECT id, slug, title FROM content_seed.tag');
        db.execute(
          'INSERT INTO song_tag(song_id, tag_id) SELECT song_id, tag_id FROM content_seed.song_tag',
        );
        db.execute(
          'INSERT INTO song_term(song_id, term, weight) '
          'SELECT song_id, term, weight FROM content_seed.song_term',
        );
        db.execute(
            'INSERT INTO term_idf(term, idf, df) SELECT term, idf, df FROM content_seed.term_idf');
        db.execute(
            'INSERT INTO song_norm(song_id, norm) SELECT song_id, norm FROM content_seed.song_norm');
        db.execute(
          'INSERT INTO song_fts(rowid, title, body) SELECT rowid, title, body FROM content_seed.song_fts',
        );
        db.execute(
          "INSERT OR REPLACE INTO meta(key, value) "
          "SELECT key, value FROM content_seed.meta "
          "WHERE key NOT IN ('last_sync', 'last_sync_user', 'content_version')",
        );

        // Removed songs (e.g. the old demo catalog) must not leave dangling
        // favourites, setlist entries or notes behind.  Keep a JSON copy next
        // to the database first: deleting six collections must not silently
        // destroy a user's notes.
        _backupRemovedUserData();
        for (final table in const [
          'favorite',
          'collection_item',
          'note',
          'recent_song',
          'song_override',
          'performance',
        ]) {
          db.execute(
            'DELETE FROM $table WHERE song_id NOT IN (SELECT id FROM song)',
          );
        }

        db.execute('COMMIT');
      } catch (_) {
        // SQLite may have rolled the transaction back by itself (for example
        // when the disk is full), in which case issuing ROLLBACK would throw a
        // second, misleading "no transaction is active" error.
        if (!db.autocommit) {
          try {
            db.execute('ROLLBACK');
          } on Object {
            // Keep the original failure.
          }
        }
        rethrow;
      }
    } finally {
      db.execute('DETACH DATABASE content_seed');
    }
  }

  void _setMeta(String key, String value) {
    db.execute(
        'INSERT OR REPLACE INTO meta(key, value) VALUES (?, ?)', [key, value]);
  }

  String? meta(String key) {
    final rows = db.select('SELECT value FROM meta WHERE key = ?', [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  int contentRevision() {
    final rows =
        db.select('SELECT COALESCE(MAX(updated_at), 0) AS ts FROM song');
    return (rows.first['ts'] as int?) ?? 0;
  }

  void close() => db.dispose();
}
