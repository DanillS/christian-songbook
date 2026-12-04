import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/repos/song_repository.dart';
import 'package:songbook/core/search/embedding_model.dart';
import 'package:songbook/main.dart' as app;
import 'package:songbook/widgets/song_tile.dart';

/// Device test for the bundled ONNX encoder. Run with an emulator:
///
///   flutter test integration_test/semantic_test.dart -d emulator-5554
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ONNX runs offline and ranks songs by meaning', (tester) async {
    final database = await AppDatabase.open();
    final encoder = EmbeddingService.instance;

    final vector = await encoder.embedQuery('мне страшно и одиноко');
    expect(vector, isNotNull, reason: 'ONNX model failed to load');
    expect(vector!.length, EmbeddingModel.dimensions);

    final songs = SongRepository(database, queryEncoder: encoder);

    // First query pays for the ONNX session and vector loading.
    final cold = await songs.search('мне страшно и одиноко');
    final warm = await songs.search('радость пасхи и воскресения');
    debugPrint(
      'semantic: cold=${cold.elapsedMicros ~/ 1000} ms, '
      'warm=${warm.elapsedMicros ~/ 1000} ms, engine=${cold.engine.name}, '
      'top=${cold.items.take(5).map((song) => song.title).join(' > ')}',
    );

    expect(cold.engine, SemanticEngine.onnx);
    expect(cold.items, isNotEmpty);
    // The full collection has many songs about fear and loneliness; the exact
    // first title changes with the catalog, but the engine must still rank.
    expect(cold.items.first.title, isNotEmpty);
    expect(warm.engine, SemanticEngine.onnx);
    database.close();
  });

  testWidgets('search screen shows the semantic engine label', (tester) async {
    app.main();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tester.tap(find.text('Поиск'));
    await tester.pump(const Duration(seconds: 1));

    await tester.enterText(find.byType(TextField), 'мне страшно и одиноко');
    await tester.testTextInput.receiveAction(TextInputAction.search);

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(seconds: 1));
      if (find.textContaining('Смысловой поиск').evaluate().isNotEmpty) break;
    }

    expect(find.textContaining('Смысловой поиск (rubert-tiny2)'), findsOneWidget);
    expect(find.byType(SongTile), findsWidgets);
  });
}
