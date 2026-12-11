import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/repos/song_repository.dart';
import 'package:songbook/core/search/query_encoder.dart';
import 'package:songbook/core/search/vectors.dart';

class _FakeEncoder implements QueryEncoder {
  _FakeEncoder(this.vector);

  final Float32List vector;
  int calls = 0;

  @override
  Future<Float32List?> embedQuery(String text) async {
    calls++;
    return vector;
  }
}

void main() {
  late Directory tempDir;
  late AppDatabase database;
  late File seed;

  setUp(() {
    seed = File('assets/seed/songs.sqlite');
    expect(seed.existsSync(), isTrue, reason: 'run content_cli build first');
    tempDir = Directory.systemTemp.createTempSync('songbook_semantic_test_');
    database =
        AppDatabase.openFile(seed.copySync('${tempDir.path}/app.sqlite'));
  });

  tearDown(() {
    database.close();
    tempDir.deleteSync(recursive: true);
  });

  Float32List vectorOf(int number) {
    final row = database.db.select(
        'SELECT dim, vector FROM song_embedding WHERE song_id = ?',
        [number]).first;
    final vector = float32FromBlob(row['vector'] as Uint8List);
    expect(vector.length, row['dim']);
    return vector;
  }

  test('seed ships one dense vector per song', () {
    final songs =
        database.db.select('SELECT COUNT(*) AS c FROM song').first['c'] as int;
    final vectors = database.db
        .select('SELECT COUNT(*) AS c FROM song_embedding')
        .first['c'] as int;
    expect(vectors, songs);
    expect(vectorOf(11).length, 312);
  });

  test('dense encoder finds a song without any lexical overlap', () async {
    final encoder = _FakeEncoder(vectorOf(16));
    final songs = SongRepository(database, queryEncoder: encoder);

    final outcome = await songs.search('квантовый лазерный резонатор');

    expect(encoder.calls, 1);
    expect(outcome.engine, SemanticEngine.onnx);
    expect(outcome.items.first.number, 16);
    expect(outcome.items.first.score, greaterThan(0.5));
  });

  test('semantic toggle off never calls the encoder', () async {
    final encoder = _FakeEncoder(vectorOf(16));
    final songs = SongRepository(database, queryEncoder: encoder);

    final nonsense =
        await songs.search('квантовый лазерный резонатор', semantic: false);
    expect(encoder.calls, 0);
    expect(nonsense.engine, SemanticEngine.none);
    expect(nonsense.items, isEmpty);

    final lexical = await songs.search('свет утро', semantic: false);
    expect(encoder.calls, 0);
    expect(lexical.engine, SemanticEngine.none);
    expect(lexical.items, isNotEmpty);
  });

  test('without an encoder search stays on TF-IDF and still works', () async {
    final songs = SongRepository(database);

    final outcome = await songs.search('свет утро');

    expect(outcome.engine, SemanticEngine.tfidf);
    expect(outcome.items, isNotEmpty);
  });

  test('Latin and Chinese queries no longer reach the Russian catalogue',
      () async {
    final songs = SongRepository(database);

    final english = await songs.search('hope');
    expect(english.terms, isEmpty);
    expect(english.items, isEmpty);

    final chinese = await songs.search('盼望');
    expect(chinese.terms, isEmpty);
    expect(chinese.items, isEmpty);
  });

  test('normalized vector is its own cosine', () {
    final vector = vectorOf(11);
    expect(cosineSimilarity(vector, vector), closeTo(1.0, 0.0001));
  });
}
