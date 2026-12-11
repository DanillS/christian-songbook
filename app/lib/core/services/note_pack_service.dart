/// Downloadable per-songbook sheet-music packs.
///
/// The APK only bundles the 800 sheets of the first collection.  Other books
/// are published as ZIP packs on the project's GitHub release.  A pack contains
/// `manifest.json` and one or more real PDF scores per song; once extracted the
/// files live in the application support directory and work offline.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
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

  static const String customPrefix = 'CUSTOM';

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

  /// Downloads and installs a whole pack, replacing any previous copy.
  Future<int> download(
    String prefix, {
    void Function(int received, int? total)? onProgress,
  }) async {
    final manifest = await this.manifest();
    final info = manifest.books[prefix.toUpperCase()];
    if (info == null || !info.isDownloadable) {
      throw NotePackException('notes-not-published');
    }

    final tmpDir = await getTemporaryDirectory();
    final tmp = File(p.join(tmpDir.path, 'notes-${info.prefix}.zip'));
    try {
      final received = await _downloadToFile(
        _resolve(manifest, info),
        tmp,
        onProgress,
      );
      if (received == 0) throw NotePackException('empty pack');

      if (info.sha256 != null && info.sha256!.isNotEmpty) {
        final digest = await sha256.bind(tmp.openRead()).first;
        if (digest.toString() != info.sha256) {
          throw NotePackException('checksum');
        }
      }

      final input = InputFileStream(tmp.path);
      try {
        final archive = ZipDecoder().decodeBuffer(input);
        final songs = _readManifest(archive);
        return await _install(
          archive.files,
          info,
          songs: songs,
          replaceAll: true,
        );
      } finally {
        input.close();
      }
    } finally {
      if (await tmp.exists()) {
        try {
          await tmp.delete();
        } on Object {
          // Best effort: the temporary directory is cleaned by the OS.
        }
      }
    }
  }

  /// Downloads only the sheets of one song.
  ///
  /// The packs are ordinary ZIP files served by GitHub, which supports HTTP
  /// range requests.  Reading the archive directory and a couple of entries is
  /// much cheaper than downloading a 60–90 MB pack just to look at one song.
  Future<int> downloadSong(
    String prefix,
    String idx, {
    void Function(int received, int? total)? onProgress,
  }) async {
    final manifest = await this.manifest();
    final info = manifest.books[prefix.toUpperCase()];
    if (info == null || !info.isDownloadable) {
      throw NotePackException('notes-not-published');
    }

    final remote = await _RemoteZip.open(_client, _resolve(manifest, info));
    try {
      final songs = <String, Object?>{};
      final manifestEntry = remote.entryByName('manifest.json');
      if (manifestEntry != null) {
        try {
          final decoded =
              jsonDecode(utf8.decode(await remote.read(manifestEntry)));
          if (decoded is Map && decoded['songs'] is Map) {
            songs.addAll((decoded['songs'] as Map).cast<String, Object?>());
          }
        } on Object {
          // Titles are cosmetic; the PDFs can still be installed.
        }
      }

      final entries = remote.entries
          .where((entry) =>
              entry.songIdx.toUpperCase() == idx.toUpperCase() &&
              entry.name.toLowerCase().endsWith('.pdf'))
          .toList()
        ..sort((a, b) => a.position.compareTo(b.position));
      if (entries.isEmpty) {
        throw NotePackException('song-has-no-sheets');
      }

      final support = await getApplicationSupportDirectory();
      final root = Directory(p.join(support.path, 'note_packs', info.prefix));
      await root.create(recursive: true);

      final total =
          entries.fold<int>(0, (sum, entry) => sum + entry.compressedSize);
      var received = 0;
      final installed =
          <({String idx, String title, String path, int position})>[];

      for (final entry in entries) {
        final bytes = await remote.read(entry);
        received += entry.compressedSize;
        onProgress?.call(received, total);

        final position = entry.position;
        final target = File(p.join(root.path, idx, '$position.pdf'));
        await target.parent.create(recursive: true);
        await target.writeAsBytes(bytes, flush: true);

        final rawNotes = songs[idx];
        var title = p.basenameWithoutExtension(entry.name);
        if (rawNotes is List) {
          final match = rawNotes.whereType<Map>().where(
                (raw) => (raw['position'] as num?)?.toInt() == position,
              );
          if (match.isNotEmpty && match.first['title'] is String) {
            title = match.first['title'] as String;
          }
        }
        installed.add((
          idx: idx,
          title: title,
          path: target.path,
          position: position,
        ));
      }

      _writeRows(info.prefix, installed, replaceAll: false);
      return installed.length;
    } finally {
      remote.close();
    }
  }

  Future<int> _downloadToFile(
    Uri uri,
    File target,
    void Function(int received, int? total)? onProgress,
  ) async {
    Object? lastError;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final request = http.Request('GET', uri);
        final response =
            await _client.send(request).timeout(const Duration(seconds: 45));
        if (response.statusCode != 200) {
          await response.stream.drain<void>();
          throw NotePackException('HTTP ${response.statusCode}');
        }
        final total = response.contentLength;
        var received = 0;
        final sink = target.openWrite();
        try {
          await for (final chunk
              in response.stream.timeout(const Duration(seconds: 90))) {
            sink.add(chunk);
            received += chunk.length;
            onProgress?.call(received, total);
          }
        } finally {
          await sink.close();
        }
        if (received == 0) throw NotePackException('empty pack');
        return received;
      } on Object catch (error) {
        lastError = error;
        if (await target.exists()) {
          try {
            await target.delete();
          } on Object {
            // Ignore and retry.
          }
        }
        if (attempt < 3) {
          await Future<void>.delayed(Duration(seconds: attempt * 2));
        }
      }
    }
    if (lastError is NotePackException) throw lastError;
    throw NotePackException('$lastError');
  }

  Map<String, Object?> _readManifest(Archive archive) {
    final manifestFile =
        archive.files.where((file) => file.name == 'manifest.json').firstOrNull;
    if (manifestFile == null) return const {};
    try {
      final decoded =
          jsonDecode(utf8.decode(manifestFile.content as List<int>));
      if (decoded is Map && decoded['songs'] is Map) {
        return (decoded['songs'] as Map).cast<String, Object?>();
      }
    } on Object {
      // Keep going: entries still carry their own file names.
    }
    return const {};
  }

  Future<int> _install(
    Iterable<ArchiveFile> files,
    NotePackInfo info, {
    required Map<String, Object?> songs,
    required bool replaceAll,
  }) async {
    final support = await getApplicationSupportDirectory();
    final root = Directory(p.join(support.path, 'note_packs', info.prefix));
    final staging = Directory('${root.path}.staging');
    if (await staging.exists()) await staging.delete(recursive: true);
    await staging.create(recursive: true);

    final entries = <({String idx, String title, String path, int position})>[];
    for (final file in files) {
      if (!file.isFile) continue;
      final name = file.name.replaceAll('\\', '/');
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
      final staged = File(p.join(staging.path, relative));
      await staged.parent.create(recursive: true);
      await staged.writeAsBytes(file.content as List<int>, flush: true);

      final idx = parts[parts.length - 2];
      final position =
          int.tryParse(p.basenameWithoutExtension(parts.last)) ?? 1;
      final rawNotes = songs[idx];
      var title = idx;
      if (rawNotes is List) {
        final match = rawNotes.whereType<Map>().where(
              (raw) => (raw['position'] as num?)?.toInt() == position,
            );
        if (match.isNotEmpty && match.first['title'] is String) {
          title = match.first['title'] as String;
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
      await staging.delete(recursive: true);
      throw NotePackException('pack has no sheets');
    }

    // Swap the fully extracted directory in one step.  A download interrupted
    // by an out-of-space error must not leave the user without the old notes.
    if (replaceAll && await root.exists()) await root.delete(recursive: true);
    await staging.rename(root.path);

    _writeRows(info.prefix, entries, replaceAll: replaceAll);
    return entries.map((entry) => entry.idx).toSet().length;
  }

  void _writeRows(
    String prefix,
    List<({String idx, String title, String path, int position})> entries, {
    required bool replaceAll,
  }) {
    final db = _database.db;
    db.execute('BEGIN IMMEDIATE');
    try {
      if (replaceAll) {
        db.execute(
          'DELETE FROM downloaded_note WHERE book_prefix = ?',
          [prefix],
        );
      } else {
        for (final idx in entries.map((entry) => entry.idx).toSet()) {
          db.execute(
            'DELETE FROM downloaded_note WHERE book_prefix = ? AND idx = ?',
            [prefix, idx],
          );
        }
      }
      for (final entry in entries) {
        db.execute(
          'INSERT OR REPLACE INTO downloaded_note'
          '(book_prefix, idx, title, path, position) VALUES (?, ?, ?, ?, ?)',
          [prefix, entry.idx, entry.title, entry.path, entry.position],
        );
      }
      db.execute('COMMIT');
    } on Object {
      db.execute('ROLLBACK');
      rethrow;
    }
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

  Future<List<SheetNote>> customNotes(int songNumber) async {
    final rows = _database.db.select(
      'SELECT title, path FROM downloaded_note '
      'WHERE book_prefix = ? AND idx = ? ORDER BY position',
      [customPrefix, '$songNumber'],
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

  Future<void> replaceCustomNotes(
    int songNumber,
    List<({String title, String path, int position})> entries,
  ) async {
    final db = _database.db;
    db.execute('BEGIN IMMEDIATE');
    try {
      db.execute(
        'DELETE FROM downloaded_note WHERE book_prefix = ? AND idx = ?',
        [customPrefix, '$songNumber'],
      );
      for (final entry in entries) {
        db.execute(
          'INSERT OR REPLACE INTO downloaded_note'
          '(book_prefix, idx, title, path, position) VALUES (?, ?, ?, ?, ?)',
          [
            customPrefix,
            '$songNumber',
            entry.title,
            entry.path,
            entry.position
          ],
        );
      }
      db.execute('COMMIT');
    } on Object {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  Future<void> clearCustomNotes(int songNumber) async {
    _database.db.execute(
      'DELETE FROM downloaded_note WHERE book_prefix = ? AND idx = ?',
      [customPrefix, '$songNumber'],
    );
  }

  Future<int> installedSongs(String prefix) async {
    final rows = _database.db.select(
      'SELECT COUNT(DISTINCT idx) AS c FROM downloaded_note WHERE book_prefix = ?',
      [prefix.toUpperCase()],
    );
    return rows.first['c'] as int;
  }

  Future<int> installedForSong(String prefix, String idx) async {
    final rows = _database.db.select(
      'SELECT COUNT(*) AS c FROM downloaded_note '
      'WHERE book_prefix = ? AND idx = ?',
      [prefix.toUpperCase(), idx],
    );
    return rows.first['c'] as int;
  }

  Future<bool> isInstalled(String prefix) async =>
      await installedSongs(prefix) > 0;
}

/// Minimal reader for the remote ZIP central directory.
///
/// Only the entries we need are fetched, which makes "download this one song"
/// possible without downloading a whole 60–90 MB pack.
class _RemoteZip {
  _RemoteZip(this._client, this._uri, this.length, this.entries);

  final http.Client _client;
  final Uri _uri;
  final int length;
  final List<_ZipEntry> entries;

  static Future<_RemoteZip> open(http.Client client, Uri uri) async {
    final probe = await _range(client, uri, 0, 0);
    final total = probe.total;
    if (total == null) {
      throw NotePackException('range-unsupported');
    }

    final tailStart = total > 65536 ? total - 65536 : 0;
    final tail = await _rangeBytes(client, uri, tailStart, total - 1);
    final eocd = _findEocd(tail);
    if (eocd == null) throw NotePackException('bad zip');

    final cdOffset = _u32(tail, eocd + 16);
    final cdSize = _u32(tail, eocd + 12);
    if (cdOffset == 0xFFFFFFFF || cdSize == 0xFFFFFFFF) {
      throw NotePackException('zip64');
    }
    final directory = await _rangeBytes(
      client,
      uri,
      cdOffset,
      cdOffset + cdSize - 1,
    );

    final entries = <_ZipEntry>[];
    var offset = 0;
    while (offset + 46 <= directory.length &&
        _u32(directory, offset) == 0x02014b50) {
      final method = _u16(directory, offset + 10);
      final crc = _u32(directory, offset + 16);
      final compressed = _u32(directory, offset + 20);
      final uncompressed = _u32(directory, offset + 24);
      final nameLength = _u16(directory, offset + 28);
      final extraLength = _u16(directory, offset + 30);
      final commentLength = _u16(directory, offset + 32);
      final localOffset = _u32(directory, offset + 42);
      if (compressed == 0xFFFFFFFF ||
          uncompressed == 0xFFFFFFFF ||
          localOffset == 0xFFFFFFFF) {
        throw NotePackException('zip64');
      }
      final name = utf8.decode(
        directory.sublist(offset + 46, offset + 46 + nameLength),
        allowMalformed: true,
      );
      entries.add(
        _ZipEntry(
          name: name.replaceAll('\\', '/'),
          method: method,
          crc32: crc,
          compressedSize: compressed,
          uncompressedSize: uncompressed,
          localOffset: localOffset,
        ),
      );
      offset += 46 + nameLength + extraLength + commentLength;
    }
    if (entries.isEmpty) throw NotePackException('bad zip');
    return _RemoteZip(client, uri, total, entries);
  }

  _ZipEntry? entryByName(String name) {
    for (final entry in entries) {
      if (entry.name == name) return entry;
    }
    return null;
  }

  Future<Uint8List> read(_ZipEntry entry) async {
    final header = await _rangeBytes(
      _client,
      _uri,
      entry.localOffset,
      entry.localOffset + 29,
    );
    if (header.length < 30 || _u32(header, 0) != 0x04034b50) {
      throw NotePackException('bad zip entry');
    }
    final nameLength = _u16(header, 26);
    final extraLength = _u16(header, 28);
    final dataStart = entry.localOffset + 30 + nameLength + extraLength;
    final compressed = await _rangeBytes(
      _client,
      _uri,
      dataStart,
      dataStart + entry.compressedSize - 1,
    );

    final Uint8List bytes;
    if (entry.method == 0) {
      bytes = compressed;
    } else if (entry.method == 8) {
      bytes = Uint8List.fromList(io.ZLibDecoder(raw: true).convert(compressed));
    } else {
      throw NotePackException('unsupported compression');
    }
    if (bytes.length != entry.uncompressedSize) {
      throw NotePackException('bad zip size');
    }
    if (getCrc32(bytes) != entry.crc32) {
      throw NotePackException('bad zip crc');
    }
    return bytes;
  }

  void close() {}
}

class _ZipEntry {
  const _ZipEntry({
    required this.name,
    required this.method,
    required this.crc32,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localOffset,
  });

  final String name;
  final int method;
  final int crc32;
  final int compressedSize;
  final int uncompressedSize;
  final int localOffset;

  List<String> get parts => name.split('/');

  int get position {
    if (parts.length < 2) return 1;
    return int.tryParse(p.basenameWithoutExtension(parts.last)) ?? 1;
  }

  String get songIdx => parts.length >= 2 ? parts[parts.length - 2] : '';
}

class _RangeProbe {
  const _RangeProbe(this.bytes, this.total);

  final Uint8List bytes;
  final int? total;
}

Future<_RangeProbe> _range(
  http.Client client,
  Uri uri,
  int start,
  int end,
) async {
  final request = http.Request('GET', uri)
    ..headers['Range'] = 'bytes=$start-$end';
  final response = await client.send(request);
  if (response.statusCode != 206) {
    await response.stream.listen(null).cancel();
    throw NotePackException('range-unsupported');
  }
  final range = response.headers['content-range'];
  int? total;
  if (range != null) {
    final slash = range.lastIndexOf('/');
    if (slash >= 0) total = int.tryParse(range.substring(slash + 1));
  }
  final bytes = await response.stream.toBytes();
  return _RangeProbe(bytes, total);
}

Future<Uint8List> _rangeBytes(
  http.Client client,
  Uri uri,
  int start,
  int end,
) async {
  final probe = await _range(client, uri, start, end);
  return probe.bytes;
}

int? _findEocd(Uint8List tail) {
  for (var i = tail.length - 22; i >= 0; i--) {
    if (_u32(tail, i) == 0x06054b50) return i;
  }
  return null;
}

int _u16(Uint8List bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

int _u32(Uint8List bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);
