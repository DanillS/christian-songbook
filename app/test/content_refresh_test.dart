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
    await favorites.toggle(11);
    // A favourite pointing at a removed demo song must be cleaned up.
    await favorites.toggle(4);

    // Simulate an old database: no sheet/credit values, stale content.
    database.db.execute('UPDATE song SET audio = NULL, sheet = NULL, credit = NULL');
    database.db.execute('DELETE FROM song WHERE number > 15');

    database.refreshContent(seed.path);

    final songs = SongRepository(database);
    final all = await songs.all();
    expect(all.length, 5152);
    expect((await songs.books()).length, 13);

    final imported = await songs.detail(11);
    expect(imported!.sheetAsset, 'assets/sheets/PV-001.pdf');
    expect(imported.credit, contains('Слова'));
    expect(imported.audioAsset, isNull);

    final vectors =
        database.db.select('SELECT COUNT(*) AS c FROM song_embedding').first['c'] as int;
    expect(vectors, all.length);

    expect(await favorites.isFavorite(11), isTrue);
    expect(await favorites.isFavorite(4), isFalse);
  });

  test('a 0.2 database gets the embedding table on open and vectors on refresh', () {
    database.db.execute('DROP TABLE song_embedding');
    database.close();

    database = AppDatabase.openFile(File('${tempDir.path}/app.sqlite'));
    final table = database.db.select(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'song_embedding'",
    );
    expect(table, isNotEmpty);

    database.refreshContent(seed.path);
    final vectors =
        database.db.select('SELECT COUNT(*) AS c FROM song_embedding').first['c'] as int;
    expect(vectors, 5152);
  });
}
