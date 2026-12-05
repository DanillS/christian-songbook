import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/models/song.dart';
import 'package:songbook/features/song/sheet_export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const song = SongDetail(
    summary: SongSummary(
      number: 12,
      idx: 'PV-012',
      title: 'Великий Бог',
      key: 'G',
      tempo: 72,
      tags: ['хвала', 'воскресение'],
      isFavorite: false,
    ),
    stanzas: [
      Stanza(
          type: 'stanza', text: 'Первая строка куплета\nВторая строка куплета'),
      Stanza(type: 'refrain', text: 'Припев с аккордами\nИ ещё одна строка'),
    ],
    chords: ['G', 'D', 'Em', 'C'],
    meter: '4/4',
    language: 'ru',
  );

  test('PDF sheet is generated with Cyrillic text and transposition', () async {
    final bytes = await SheetExporter.build(song, key: 'A');

    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('exported header uses the printed collection number', () {
    const imported = SongDetail(
      summary: SongSummary(
        number: 703,
        idx: 'PV-693',
        title: 'Импортированная песня',
        key: 'C',
        tempo: 70,
        tags: [],
        isFavorite: false,
      ),
      stanzas: [Stanza(type: 'stanza', text: 'Строка')],
      chords: [],
      meter: '4/4',
      language: 'ru',
    );

    expect(
      SheetExporter.headerTitle(imported),
      '№ 693 · Импортированная песня',
    );
    expect(SheetExporter.fileName(imported), 'song-693.pdf');
  });
}
