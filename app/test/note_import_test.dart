import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/services/note_import_service.dart';
import 'package:songbook/core/services/note_pack_service.dart';

void main() {
  late Directory tempDir;
  late AppDatabase database;
  late NotePackService packs;
  late Directory support;

  setUpAll(() {
    final seed = File('assets/seed/songs.sqlite');
    expect(seed.existsSync(), isTrue, reason: 'run content_cli build first');
    tempDir = Directory.systemTemp.createTempSync('songbook_import_test_');
    support = Directory('${tempDir.path}/support')..createSync(recursive: true);
    database = AppDatabase.openFile(
      seed.copySync('${tempDir.path}/test.sqlite'),
    );
    packs = NotePackService(database);
  });

  setUp(() async {
    await packs.clearCustomNotes(12);
    final dir = Directory('${support.path}/note_custom/12');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  tearDownAll(() {
    database.close();
    tempDir.deleteSync(recursive: true);
  });

  NoteImportService service(MockClient client) => NoteImportService(
        packs,
        client: client,
        supportDirectory: () async => support,
      );

  test('imports every PDF linked from a page and keeps them offline', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/node/10025') {
        return http.Response(
          '''
          <html><body>
            <a href="/sites/default/files/keyboard.pdf">Фортепиано</a>
            <a href='/sites/default/files/guitar.pdf?v=2'><span>Гитара</span></a>
            <a href="/sites/default/files/keyboard.pdf">Фортепиано (ещё раз)</a>
            <a href="/node/10026">Другая песня</a>
          </body></html>
          ''',
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      }
      if (request.url.path.endsWith('.pdf')) {
        return http.Response.bytes(
          _pdf,
          200,
          headers: {'content-type': 'application/pdf'},
        );
      }
      return http.Response('not found', 404);
    });

    final count = await service(client).import(
      12,
      'https://noty-bratstvo.org/node/10025',
    );

    expect(count, 2);
    final notes = await packs.customNotes(12);
    expect(notes.map((note) => note.title), ['Фортепиано', 'Гитара']);
    for (final note in notes) {
      expect(File(note.filePath!).existsSync(), isTrue);
      expect(File(note.filePath!).readAsBytesSync(), _pdf);
    }
    expect(notes.first.filePath, endsWith('note_custom/12/1.pdf'));
  });

  test('accepts a direct PDF link', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), 'https://example.org/score.pdf');
      return http.Response.bytes(_pdf, 200);
    });

    final count = await service(client).import(12, 'example.org/score.pdf');

    expect(count, 1);
    final notes = await packs.customNotes(12);
    expect(notes.single.title, 'score');
  });

  test('explains a page without PDF links', () async {
    final client = MockClient(
      (request) async => http.Response('<html>no scores</html>', 200),
    );

    expect(
      () => service(client).import(12, 'https://example.org/page'),
      throwsA(
        isA<NoteImportException>().having((e) => e.code, 'code', 'no-pdf'),
      ),
    );
  });

  test('rejects links that do not return a PDF', () async {
    final client = MockClient(
      (request) async => http.Response('<html>login</html>', 200),
    );

    expect(
      () => service(client).import(12, 'https://example.org/score.pdf'),
      throwsA(
        isA<NoteImportException>().having((e) => e.code, 'code', 'not-a-pdf'),
      ),
    );
  });

  test('removes imported scores together with their files', () async {
    final client = MockClient(
      (request) async => http.Response.bytes(_pdf, 200),
    );
    await service(client).import(12, 'https://example.org/score.pdf');
    expect(await packs.customNotes(12), isNotEmpty);

    await service(client).remove(12);

    expect(await packs.customNotes(12), isEmpty);
    expect(Directory('${support.path}/note_custom/12').existsSync(), isFalse);
  });
}

/// Minimal byte sequence that starts like a PDF; the importer only checks the
/// header and stores bytes verbatim.
final Uint8List _pdf = Uint8List.fromList(
  '%PDF-1.4\n1 0 obj\n<<>>\nendobj\ntrailer\n<<>>\n%%EOF\n'.codeUnits,
);
