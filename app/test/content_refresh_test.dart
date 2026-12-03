import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/repos/favorite_repository.dart';
import 'package:songbook/core/repos/song_repository.dart';

void main() {
  late Directory tempDir;
  late File seed;
  late AppDatabase database;

  setUp(() {
    seed = File('assets/seed/songs.sqlite');
    expect(seed.existsSync(), isTrue, reason: 'run content_cli build first');
    tempDir = Directory.systemTemp.createTempSync('songbook_refresh_test_');
    database = AppDatabase.openFile(seed.copySync('${tempDir.path}/app.sqlite'));
  });

  tearDown(() {
    database.close();
    tempDir.deleteSync(recursive: true);
  });

  test('content refresh replaces songs but keeps user data', () async {
    final favorites = FavoriteRepository(database);
    await favorites.toggle(4);

    // Simulate an old database: no audio/sheet values, stale content.
    database.db.execute('UPDATE song SET audio = NULL, sheet = NULL');
    database.db.execute('DELETE FROM song WHERE number > 3');

    database.refreshContent(seed.path);

    final songs = SongRepository(database);
    final all = await songs.all();
    expect(all.length, greaterThanOrEqualTo(10));

    final detail = await songs.detail(1);
    expect(detail!.audioAsset, isNotNull);
    expect(detail.audioAsset, contains('assets/audio/'));

    expect(await favorites.isFavorite(4), isTrue);
  });
}
