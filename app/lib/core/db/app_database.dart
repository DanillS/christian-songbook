/// Offline SQLite database: copies the shipped seed on first launch.
library;

import 'dart:io';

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
  static const String _fileName = 'songbook.sqlite';

  /// Opens (and seeds on first run) the app database.
  static Future<AppDatabase> open() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, _fileName));

    if (!await file.exists()) {
      final data = await rootBundle.load(seedAsset);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await file.writeAsBytes(bytes, flush: true);
    }

    return openFile(file);
  }

  /// Opens an existing database file (used by tests and tools).
  static AppDatabase openFile(File file) {
    final db = sqlite3.open(file.path);
    db.execute('PRAGMA foreign_keys = ON;');
    db.execute('PRAGMA journal_mode = WAL;');
    for (final statement in kUserSchema) {
      db.execute(statement);
    }
    return AppDatabase._(db, file.path);
  }

  /// In-memory database with the same schema (tests, previews).
  static AppDatabase inMemory() {
    final db = sqlite3.openInMemory();
    db.execute('PRAGMA foreign_keys = ON;');
    for (final statement in kUserSchema) {
      db.execute(statement);
    }
    return AppDatabase._(db, ':memory:');
  }

  String? meta(String key) {
    final rows = db.select('SELECT value FROM meta WHERE key = ?', [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  int contentRevision() {
    final rows = db.select('SELECT COALESCE(MAX(updated_at), 0) AS ts FROM song');
    return (rows.first['ts'] as int?) ?? 0;
  }

  void close() => db.dispose();
}
