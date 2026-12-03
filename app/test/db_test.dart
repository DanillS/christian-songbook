import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/repos/favorite_repository.dart';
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
    expect(all.length, greaterThanOrEqualTo(10));
    expect(all.first.number, 1);
    expect(all.first.title, isNotEmpty);
  });

  test('song detail contains stanzas and chords', () async {
    final detail = await songs.detail(1);
    expect(detail, isNotNull);
    expect(detail!.stanzas.length, greaterThanOrEqualTo(2));
    expect(detail.chords, isNotEmpty);
    expect(detail.stanzas.any((s) => s.isRefrain), isTrue);
  });

  test('fts finds a word from the lyrics', () async {
    final outcome = await songs.search('надежда', semantic: false);
    expect(outcome.items, isNotEmpty);
    expect(outcome.elapsedMicros, greaterThan(0));
  });

  test('tf-idf search ranks semantically related songs', () async {
    final outcome = await songs.search('свет утро', semantic: true);
    expect(outcome.items, isNotEmpty);
    expect(outcome.items.first.score, isNotNull);
  });

  test('finds a song by its number', () async {
    final outcome = await songs.search('5');
    expect(outcome.items.single.number, 5);
  });

  test('favorites toggle round-trip', () async {
    final favorites = FavoriteRepository(database);
    await favorites.toggle(2);
    expect(await favorites.isFavorite(2), isTrue);
    expect((await favorites.list()).length, 1);
    await favorites.toggle(2);
    expect(await favorites.isFavorite(2), isFalse);
  });

  test('setlist lifecycle', () async {
    final setlists = SetlistRepository(database);
    final id = await setlists.create('Тестовое служение');
    await setlists.addSong(id, 3);
    await setlists.addSong(id, 5);

    final items = await setlists.items(id);
    expect(items.map((i) => i.songNumber), [3, 5]);

    await setlists.removeSong(id, 3);
    expect((await setlists.items(id)).single.songNumber, 5);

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
    final record = (await submissions.list()).firstWhere((item) => item.id == id);
    expect(record.payload['title'], 'Тестовая песня');
    expect(record.status, 'queued');

    await submissions.setStatus(id, 'changes_requested', comment: 'Поправьте припев');
    final updated = (await submissions.list()).firstWhere((item) => item.id == id);
    expect(updated.status, 'changes_requested');
    expect(updated.comment, 'Поправьте припев');
  });
}
