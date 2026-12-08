import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/providers.dart';
import 'package:songbook/core/repos/song_repository.dart';
import 'package:songbook/features/search/search_screen.dart';
import 'package:songbook/l10n/l10n.dart';

/// Simulates a corrupt search index so the screen must render an error state.
class _FailingSongRepository extends SongRepository {
  _FailingSongRepository(super.database);

  @override
  Future<SearchOutcome> search(String query, {bool semantic = true}) async {
    throw StateError('index is broken');
  }
}

void main() {
  testWidgets('search failure shows a retry action instead of hanging',
      (tester) async {
    final database = AppDatabase.inMemory();
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          songRepositoryProvider
              .overrideWithValue(_FailingSongRepository(database)),
        ],
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SearchScreen(),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'свет');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    expect(find.text('Поиск не удался'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
