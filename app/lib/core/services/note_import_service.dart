/// Imports sheet music from a user-supplied web page or direct PDF link.
///
/// The songbook never crawls a site: the user opens a page in the browser,
/// copies its address and pastes it into the app.  The page is fetched once,
/// every PDF link on it is downloaded, and the files are stored next to the
/// downloaded packs so they keep working offline.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/song.dart';
import 'note_pack_service.dart';

class NoteImportException implements Exception {
  const NoteImportException(this.code);

  final String code;

  @override
  String toString() => code;
}

/// Downloads scores linked from a page (for example a noty-bratstvo.org node)
/// and remembers them per song.
class NoteImportService {
  NoteImportService(
    this._packs, {
    http.Client? client,
    Future<Directory> Function()? supportDirectory,
  })  : _client = client ?? http.Client(),
        _supportDirectory = supportDirectory ?? getApplicationSupportDirectory;

  static const int maxFiles = 40;
  static const Duration _timeout = Duration(seconds: 45);

  final NotePackService _packs;
  final http.Client _client;
  final Future<Directory> Function() _supportDirectory;

  Future<Directory> _root() async {
    final support = await _supportDirectory();
    final root = Directory(p.join(support.path, 'note_custom'));
    await root.create(recursive: true);
    return root;
  }

  Future<List<SheetNote>> notes(int songNumber) =>
      _packs.customNotes(songNumber);

  /// Downloads all PDF scores found at [rawUrl].
  ///
  /// [onProgress] receives the number of downloaded files and the total number
  /// of files, which is more useful than bytes when a page has several scores.
  Future<int> import(
    int songNumber,
    String rawUrl, {
    void Function(int done, int total)? onProgress,
  }) async {
    final url = _normalize(rawUrl);
    final root = await _root();
    final staging = Directory(p.join(root.path, '.import-$songNumber'));
    if (await staging.exists()) {
      await staging.delete(recursive: true);
    }
    await staging.create(recursive: true);

    try {
      final scores = await _collect(url);
      if (scores.isEmpty) throw const NoteImportException('no-pdf');
      if (scores.length > maxFiles) {
        throw const NoteImportException('too-many-pdfs');
      }

      final entries = <({String title, String path, int position})>[];
      for (var i = 0; i < scores.length; i++) {
        final score = scores[i];
        final bytes = await _fetchBytes(score.uri);
        if (!_looksLikePdf(bytes)) {
          throw const NoteImportException('not-a-pdf');
        }
        final position = i + 1;
        final file = File(p.join(staging.path, '$position.pdf'));
        await file.writeAsBytes(bytes, flush: true);
        entries.add((title: score.title, path: file.path, position: position));
      }

      final target = Directory(p.join(root.path, '$songNumber'));
      if (await target.exists()) await target.delete(recursive: true);
      await staging.rename(target.path);

      await _packs.replaceCustomNotes(
        songNumber,
        entries
            .map((entry) => (
                  title: entry.title,
                  path: p.join(target.path, '${entry.position}.pdf'),
                  position: entry.position,
                ))
            .toList(),
      );
      onProgress?.call(entries.length, entries.length);
      return entries.length;
    } finally {
      if (await staging.exists()) {
        try {
          await staging.delete(recursive: true);
        } on Object {
          // Leftovers are removed on the next import attempt.
        }
      }
    }
  }

  /// Forgets the imported scores of one song and removes their files.
  Future<void> remove(int songNumber) async {
    await _packs.clearCustomNotes(songNumber);
    final root = await _root();
    final target = Directory(p.join(root.path, '$songNumber'));
    if (await target.exists()) {
      await target.delete(recursive: true);
    }
  }

  Uri _normalize(String raw) {
    var value = raw.trim();
    if (value.isEmpty) throw const NoteImportException('invalid-url');
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) {
      throw const NoteImportException('invalid-url');
    }
    return uri;
  }

  Future<List<_ScoreLink>> _collect(Uri url) async {
    if (_isPdfUrl(url)) {
      return [_ScoreLink(url, _titleFromUrl(url))];
    }
    final response = await _client
        .get(url, headers: const {'User-Agent': _userAgent}).timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw NoteImportException('http-${response.statusCode}');
    }

    final contentType = response.headers['content-type'] ?? '';
    if (contentType.contains('pdf')) {
      return [_ScoreLink(url, _titleFromUrl(url))];
    }

    final html = response.body;
    final links = _pdfLinks(html, url);
    return links;
  }

  Future<Uint8List> _fetchBytes(Uri url) async {
    final response = await _client
        .get(url, headers: const {'User-Agent': _userAgent}).timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw NoteImportException('http-${response.statusCode}');
    }
    return response.bodyBytes;
  }

  static const String _userAgent =
      'Songbook/0.8 (offline hymn book; user-initiated download)';

  static bool _isPdfUrl(Uri url) => url.path.toLowerCase().endsWith('.pdf');

  static bool _looksLikePdf(Uint8List bytes) {
    if (bytes.length < 5) return false;
    return bytes[0] == 0x25 && // %
        bytes[1] == 0x50 && // P
        bytes[2] == 0x44 && // D
        bytes[3] == 0x46 && // F
        bytes[4] == 0x2D; // -
  }

  static String _titleFromUrl(Uri url) {
    final name = p.basenameWithoutExtension(
      Uri.decodeComponent(url.path),
    );
    if (name.trim().isEmpty) return 'PDF';
    return name.replaceAll('_', ' ').trim();
  }

  /// Extracts PDF links from a page in document order, without duplicates.
  static List<_ScoreLink> _pdfLinks(String html, Uri base) {
    final pattern = RegExp(
      r'''<a\b[^>]*?href\s*=\s*("([^"]*)"|'([^']*)')[^>]*>(.*?)</a>''',
      caseSensitive: false,
      dotAll: true,
    );
    final seen = <String>{};
    final result = <_ScoreLink>[];
    for (final match in pattern.allMatches(html)) {
      final href = _decode(match.group(2) ?? match.group(3) ?? '').trim();
      if (href.isEmpty || href.startsWith('#')) continue;
      final resolved = base.resolve(href);
      if (!_isPdfUrl(resolved)) continue;
      final key = resolved.replace(fragment: '').toString();
      if (!seen.add(key)) continue;

      final text = _stripTags(_decode(match.group(4) ?? '')).trim();
      result.add(
        _ScoreLink(
          Uri.parse(key),
          text.isEmpty || text.toLowerCase() == 'pdf'
              ? _titleFromUrl(resolved)
              : text,
        ),
      );
    }
    return result;
  }

  static String _stripTags(String value) =>
      value.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ');

  static String _decode(String value) {
    var text = value
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
    text = text.replaceAllMapped(
      RegExp(r'&#(x[0-9a-fA-F]+|\d+);'),
      (match) {
        final raw = match.group(1)!;
        final code = raw.startsWith('x') || raw.startsWith('X')
            ? int.tryParse(raw.substring(1), radix: 16)
            : int.tryParse(raw);
        return code == null ? match.group(0)! : String.fromCharCode(code);
      },
    );
    return text;
  }
}

class _ScoreLink {
  const _ScoreLink(this.uri, this.title);

  final Uri uri;
  final String title;
}
