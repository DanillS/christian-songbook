import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/repos/song_repository.dart';

void main() {
  late AppDatabase database;
  late Directory tempDir;

  setUp(() {
    final seed = File('assets/seed/songs.sqlite');
    expect(seed.existsSync(), isTrue, reason: 'run content_cli build first');
    tempDir = Directory.systemTemp.createTempSync('songbook_translation_test_');
    database =
        AppDatabase.openFile(seed.copySync('${tempDir.path}/app.sqlite'));
  });

  tearDown(() {
    database.close();
    tempDir.deleteSync(recursive: true);
  });

  test('shipped seed contains offline translations', () {
    final rows = database.db.select(
      'SELECT locale, COUNT(*) AS c FROM song_translation GROUP BY locale',
    );
    final counts = {
      for (final row in rows) row['locale'] as String: row['c'] as int,
    };
    expect(counts['en'], greaterThanOrEqualTo(5000));
    expect(counts['ru'], greaterThanOrEqualTo(2000));
    expect(counts['zh'], greaterThanOrEqualTo(5000));
  });

  test('interface locale switches title and lyrics', () async {
    final rows = database.db
        .select('SELECT COUNT(*) AS c FROM stanza WHERE song_id = 11');
    final count = rows.first['c'] as int;
    final body = jsonEncode([
      for (var i = 0; i < count; i++) 'Translated verse ${i + 1}',
    ]);
    database.db.execute(
      'INSERT OR REPLACE INTO song_translation'
      '(song_id, locale, title, body, engine, updated_at) '
      'VALUES (11, ?, ?, ?, ?, ?)',
      ['en', 'Listen to the story of love', body, 'test', 0],
    );

    final english = await SongRepository(database, locale: 'en').detail(11);
    expect(english, isNotNull);
    expect(english!.title, 'Listen to the story of love');
    expect(english.translated, isTrue);
    expect(english.stanzas.length, count);
    expect(english.stanzas.first.text, 'Translated verse 1');
    expect(english.stanzas[1].isRefrain, isTrue,
        reason: 'refrain markers must follow the original structure');

    final russian = await SongRepository(database, locale: 'ru').detail(11);
    expect(russian, isNotNull);
    expect(russian!.translated, isFalse);
    expect(russian.title, isNot('Listen to the story of love'));

    final list = await SongRepository(database, locale: 'en').all();
    expect(
      list.firstWhere((song) => song.number == 11).title,
      'Listen to the story of love',
    );
  });
}
