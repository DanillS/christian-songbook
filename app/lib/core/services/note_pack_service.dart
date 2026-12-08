/// Downloadable per-songbook sheet-music packs.
///
/// The APK only bundles the 800 sheets of the first collection.  Other books
/// are published as ZIP packs on the project's GitHub release.  A pack contains
/// `manifest.json` and one or more real PDF scores per song; once extracted the
/// files live in the application support directory and work offline.
library;

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/app_database.dart';
import '../models/song.dart';

class NotePackInfo {
  const NotePackInfo({
    required this.prefix,
    required this.bundled,
    required this.songCount,
    required this.fileCount,
    required this.bytes,
    this.url,
    this.sha256,
  });

  final String prefix;
  final bool bundled;
  final int songCount;
  final int fileCount;
  final int bytes;
  final String? url;
  final String? sha256;

  bool get isDownloadable => url != null && url!.isNotEmpty;

  static NotePackInfo? fromJson(Map<String, Object?> raw) {
    final prefix = raw['prefix'];
    if (prefix is! String) return null;
    return NotePackInfo(
      prefix: prefix.toUpperCase(),
      bundled: raw['bundled'] == true,
      songCount: (raw['songs'] as num?)?.toInt() ?? 0,
      fileCount: (raw['files'] as num?)?.toInt() ?? 0,
      bytes: (raw['bytes'] as num?)?.toInt() ?? 0,
      url: raw['url'] as String?,
      sha256: raw['sha256'] as String?,
    );
  }
}

class NotePackManifest {
  const NotePackManifest({required this.baseUrl, required this.books});

  final String baseUrl;
  final Map<String, NotePackInfo> books;

  static Future<NotePackManifest> load() async {
    final raw = jsonDecode(await rootBundle.loadString(kAsset)) as Map;
    final base = (raw['base_url'] as String?) ?? '';
    final books = <String, NotePackInfo>{};
    final list = raw['books'];
    if (list is List) {
      for (final item in list) {
        if (item is! Map) continue;
        final info = NotePackInfo.fromJson(item.cast<String, Object?>());
        if (info != null) books[info.prefix] = info;
      }
    }
    return NotePackManifest(baseUrl: base, books: books);
  }

  static const String kAsset = 'assets/seed/note_packs.json';
}

class NotePackException implements Exception {
  NotePackException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NotePackService {
  NotePackService(this._database, {http.Client? client})
      : _client = client ?? http.Client();

  final AppDatabase _database;
  final http.Client _client;

  Future<NotePackManifest> manifest() => NotePackManifest.load();

  Future<NotePackInfo?> info(String prefix) async {
    final manifest = await this.manifest();
    return manifest.books[prefix.toUpperCase()];
  }

  Uri _resolve(NotePackManifest manifest, NotePackInfo info) {
    final raw = info.url!;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Uri.parse(raw);
    }
    final base = manifest.baseUrl.endsWith('/')
        ? manifest.baseUrl.substring(0, manifest.baseUrl.length - 1)
        : manifest.baseUrl;
    return Uri.parse('$base/$raw');
  }

  /// Downloads and installs a pack, replacing any previous copy.
  Future<int> download(
    String prefix, {
    void Function(int received, int? total)? onProgress,
  }) async {
    final manifest = await this.manifest();
    final info = manifest.books[prefix.toUpperCase()];
    if (info == null || !info.isDownloadable) {
      throw NotePackException('notes-not-published');
    }

    final response =
        await _client.send(http.Request('GET', _resolve(manifest, info)));
    if (response.statusCode != 200) {
      throw NotePackException('HTTP ${response.statusCode}');
    }

    final total = response.contentLength;
    final chunks = <int>[];
    var received = 0;
    await for (final chunk in response.stream) {
      chunks.addAll(chunk);
      received += chunk.length;
      onProgress?.call(received, total);
    }
    if (chunks.isEmpty) throw NotePackException('empty pack');

    final archive = ZipDecoder().decodeBytes(chunks);
    final manifestFile =
        archive.files.where((file) => file.name == 'manifest.json').firstOrNull;
    if (manifestFile == null) throw NotePackException('pack has no manifest');
    final pack = jsonDecode(
      utf8.decode(manifestFile.content as List<int>),
    ) as Map;
    final songs = (pack['songs'] as Map?) ?? const {};

    final support = await getApplicationSupportDirectory();
    final root = Directory(p.join(support.path, 'note_packs', info.prefix));
    if (await root.exists()) await root.delete(recursive: true);
    await root.create(recursive: true);

    final entries = <({String idx, String title, String path, int position})>[];
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final name = file.name;
      if (name == 'manifest.json') continue;
      // Packs are built as "<PREFIX>/<IDX>/<n>.pdf"; older exports sometimes
      // omit the leading collection folder. Strip it when present so files
      // always land directly under the per-book cache directory.
      final parts = name.split('/');
      final start =
          parts.isNotEmpty && parts.first.toUpperCase() == info.prefix ? 1 : 0;
      if (parts.length - start < 2) continue;
      final relative = p.joinAll(parts.sublist(start));
      final target = File(p.join(root.path, relative));
      await target.parent.create(recursive: true);
      await target.writeAsBytes(file.content as List<int>, flush: true);

      final idx = parts[parts.length - 2];
      final position =
          int.tryParse(p.basenameWithoutExtension(parts.last)) ?? 1;
      final rawNotes = songs[idx];
      var title = idx;
      if (rawNotes is List && position - 1 < rawNotes.length) {
        final raw = rawNotes[position - 1];
        if (raw is Map && raw['title'] is String) {
          title = raw['title'] as String;
        }
      }
      entries.add((
        idx: idx,
        title: title,
        path: target.path,
        position: position,
      ));
    }

    if (entries.isEmpty) {
      await root.delete(recursive: true);
      throw NotePackException('pack has no sheets');
    }

    final db = _database.db;
    db.execute('BEGIN IMMEDIATE');
    try {
      db.execute(
        'DELETE FROM downloaded_note WHERE book_prefix = ?',
        [info.prefix],
      );
      for (final entry in entries) {
        db.execute(
          'INSERT OR REPLACE INTO downloaded_note'
          '(book_prefix, idx, title, path, position) VALUES (?, ?, ?, ?, ?)',
          [
            info.prefix,
            entry.idx,
            entry.title,
            entry.path,
            entry.position,
          ],
        );
      }
      db.execute(
        'INSERT OR REPLACE INTO meta(key, value) VALUES (?, ?)',
        ['note_pack_${info.prefix}', '${info.sha256 ?? info.bytes}'],
      );
      db.execute('COMMIT');
    } on Object {
      db.execute('ROLLBACK');
      rethrow;
    }

    return entries.map((entry) => entry.idx).toSet().length;
  }

  Future<List<SheetNote>> notesFor(String prefix, String idx) async {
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

  Future<int> installedSongs(String prefix) async {
    final rows = _database.db.select(
      'SELECT COUNT(DISTINCT idx) AS c FROM downloaded_note WHERE book_prefix = ?',
      [prefix.toUpperCase()],
    );
    return rows.first['c'] as int;
  }

  Future<bool> isInstalled(String prefix) async =>
      await installedSongs(prefix) > 0;
}
