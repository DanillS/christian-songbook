import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/main.dart';

void main() {
  testWidgets('a startup failure shows the retry screen instead of a blank app',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      SongbookBootstrap(
        openDatabase: () async {
          attempts++;
          throw StateError('No space left on device');
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(
        find.textContaining('Не удалось запустить приложение'), findsOneWidget);
    expect(find.textContaining('No space left on device'), findsOneWidget);
    expect(find.textContaining('Повторить'), findsOneWidget);

    await tester.tap(find.textContaining('Повторить'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.textContaining('No space left on device'), findsOneWidget);
  });

  testWidgets('a slow startup shows a progress indicator', (tester) async {
    final pending = Completer<AppDatabase>();
    addTearDown(() {
      if (!pending.isCompleted) {
        pending.completeError(StateError('test finished'));
      }
    });

    await tester.pumpWidget(
      SongbookBootstrap(openDatabase: () => pending.future),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
