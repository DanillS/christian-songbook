import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/repos/favorite_repository.dart';
import 'package:songbook/core/repos/activity_repository.dart';
import 'package:songbook/core/repos/setlist_repository.dart';
import 'package:songbook/core/repos/song_repository.dart';
import 'package:songbook/core/repos/submission_repository.dart';

void main() {
  late AppDatabase database;
  late SongRepository songs;
  late Directory tempDir;

  setUpAll(() {
    final seed = File('assets/seed/songs.sqlite');
    expect(seed.existsSync(), isTrue, reason: 'run content_cli build first');
    // Work on a copy: tests write favourites/setlists and must not pollute the
    // shipped seed asset.
    tempDir = Directory.systemTemp.createTempSync('songbook_db_test_');
    final copy = seed.copySync('${tempDir.path}/test.sqlite');
    database = AppDatabase.openFile(copy);
    songs = SongRepository(database);
  });

  tearDownAll(() {
    database.close();
    tempDir.deleteSync(recursive: true);
  });

  test('catalog is readable offline', () async {
    final all = await songs.all();
    expect(all.length, 5152);
    expect(all.first.number, 11);
    expect(all.first.idx, 'PV-001');
    expect(all.first.title, isNotEmpty);
  });

  test('library exposes all hymn books and scopes songs by book', () async {
    final books = await songs.books();
    expect(books.length, 13);
    expect(books.first.title, 'Песнь Возрождения');
    expect(books.map((book) => book.songCount).reduce((a, b) => a + b), 5152);

    final second = await songs.all(bookId: 2);
    expect(second.length, 370);
    expect(second.every((song) => song.bookTitle == 'Прекрасный удел'), isTrue);
    expect(second.first.idx, 'PU-001');
    expect(second.first.labelNumber, '1');
  });

  test('song detail contains stanzas, notes and no invented chords', () async {
    final detail = await songs.detail(11);
    expect(detail, isNotNull);
    expect(detail!.stanzas.length, greaterThanOrEqualTo(2));
    expect(detail.chords, isEmpty);
    expect(detail.sheetAsset, 'assets/sheets/PV-001.pdf');
    expect(detail.stanzas.any((s) => s.isRefrain), isTrue);
  });

  test('fts finds a word from the lyrics', () async {
    final outcome = await songs.search('повесть любви', semantic: false);
    expect(outcome.items, isNotEmpty);
    expect(outcome.items.first.idx, 'PV-001');
    expect(outcome.elapsedMicros, greaterThan(0));
  });

  test('tf-idf search ranks semantically related songs', () async {
    final outcome = await songs.search('свет утро', semantic: true);
    expect(outcome.items, isNotEmpty);
    expect(outcome.items.first.score, isNotNull);
  });

  test('finds songs by a printed number in every hymn book', () async {
    final outcome = await songs.search('5');
    expect(outcome.items, isNotEmpty);
    expect(outcome.items.every((song) => song.labelNumber == '5'), isTrue);
    expect(outcome.items.first.number, 15);
    expect(outcome.items.first.idx, 'PV-005');
  });

  test('imported song has offline notes, credit and collection number',
      () async {
    final detail = await songs.detail(11);
    expect(detail, isNotNull);
    expect(detail!.summary.idx, 'PV-001');
    expect(detail.sheetAsset, 'assets/sheets/PV-001.pdf');
    expect(File(detail.sheetAsset!).existsSync(), isTrue);
    expect(detail.stanzas, isNotEmpty);
    expect(detail.credit, contains('Слова'));

    final found = await songs.search('693');
    final pv693 = found.items.firstWhere((song) => song.idx == 'PV-693');
    expect(pv693.labelNumber, '693');
  });

  test('every imported score is bundled and is a real PDF', () async {
    final rows = database.db.select(
      'SELECT sheet FROM song WHERE sheet IS NOT NULL ORDER BY number',
    );
    expect(rows.length, 800);
    for (final row in rows) {
      final file = File(row['sheet'] as String);
      expect(file.existsSync(), isTrue, reason: file.path);
      final handle = file.openSync();
      final header = handle.readSync(4);
      handle.closeSync();
      expect(String.fromCharCodes(header), '%PDF', reason: file.path);
    }
  });

  test('favorites toggle round-trip', () async {
    final favorites = FavoriteRepository(database);
    await favorites.toggle(11);
    expect(await favorites.isFavorite(11), isTrue);
    expect((await favorites.list()).length, 1);
    await favorites.toggle(11);
    expect(await favorites.isFavorite(11), isFalse);
  });

  test('setlist lifecycle', () async {
    final setlists = SetlistRepository(database);
    final id = await setlists.create('Тестовое служение');
    expect(await setlists.addSong(id, 11), isTrue);
    expect(await setlists.addSong(id, 15), isTrue);
    expect(await setlists.addSong(id, 16), isTrue);
    expect(await setlists.addSong(id, 15), isFalse, reason: 'duplicate song');

    final items = await setlists.items(id);
    expect(items.map((i) => i.songNumber), [11, 15, 16]);
    expect(items.map((i) => i.position), [1, 2, 3]);

    await setlists.removeSong(id, 15);
    final renumbered = await setlists.items(id);
    expect(renumbered.map((i) => i.songNumber), [11, 16]);
    expect(renumbered.map((i) => i.position), [1, 2],
        reason: 'positions stay contiguous');

    await setlists.delete(id);
    expect(await setlists.items(id), isEmpty);
  });

  test('submission queue round-trip', () async {
    final submissions = SubmissionRepository(database);
    final id = await submissions.create(
      type: 'song_text',
      payload: {
        'title': 'Тестовая песня',
        'stanzas': [
          {
            'type': 'stanza',
            'lines': ['первая строка', 'вторая строка'],
          },
        ],
      },
    );

    expect(await submissions.pendingCount(), 1);
    final record =
        (await submissions.list()).firstWhere((item) => item.id == id);
    expect(record.payload['title'], 'Тестовая песня');
    expect(record.status, 'queued');

    await submissions.setStatus(id, 'changes_requested',
        comment: 'Поправьте припев');
    final updated =
        (await submissions.list()).firstWhere((item) => item.id == id);
    expect(updated.status, 'changes_requested');
    expect(updated.comment, 'Поправьте припев');
  });

  test('activity keeps recent songs, notes, overrides and history', () async {
    final activity = ActivityRepository(database);
    await activity.clearRecent();
    await activity.touchRecent(11);
    await activity.touchRecent(15);
    await activity.touchRecent(11);

    final recent = await activity.recent();
    expect(recent.map((song) => song.number), [11, 15]);

    await activity.saveNote(11, '  петь тише  ');
    expect(await activity.note(11), 'петь тише');
    await activity.saveNote(11, '   ');
    expect(await activity.note(11), isNull);

    await activity.saveOverride(11, key: 'A', tempo: 72);
    final override = await activity.override(11);
    expect(override?.key, 'A');
    expect(override?.tempo, 72);
    await activity.saveOverride(11);
    expect(await activity.override(11), isNull);

    await activity.addPerformance(11, key: 'A', tempo: 72);
    final history = await activity.performances(11);
    expect(history, hasLength(1));
    expect(history.first.key, 'A');
    expect(history.first.tempo, 72);
  });
}
