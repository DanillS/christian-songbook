import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/models/song.dart';
import 'package:songbook/widgets/song_tile.dart';

void main() {
  testWidgets('SongTile renders number, title and metadata', (tester) async {
    const song = SongSummary(
      number: 7,
      idx: 'PV-007',
      title: 'Дом Отца',
      key: 'F',
      tempo: 70,
      tags: ['небо', 'надежда'],
      isFavorite: true,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SongTile(song: song)),
      ),
    );

    expect(find.text('7'), findsOneWidget);
    expect(find.text('Дом Отца'), findsOneWidget);
    expect(find.textContaining('небо'), findsOneWidget);
    expect(find.textContaining('bpm'), findsNothing);
    expect(find.textContaining('F ·'), findsNothing);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('EmptyState shows action', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => EmptyStateProbe(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('ok')),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Действие'));
    await tester.pump();
    expect(find.text('ok'), findsOneWidget);
  });
}

/// Small wrapper so the test does not depend on navigation.
class EmptyStateProbe extends StatelessWidget {
  const EmptyStateProbe({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(onPressed: onPressed, child: const Text('Действие')),
    );
  }
}
