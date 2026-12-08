import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/search/text.dart';
import 'package:songbook/core/search/transpose.dart';

void main() {
  group('tokenizer', () {
    test('normalizes ё and strips stopwords', () {
      final tokens = tokenize('Надёжда и мир в сердце');
      expect(tokens, contains('надежд'));
      expect(tokens, isNot(contains('и')));
      expect(tokens, isNot(contains('в')));
    });

    test('stems common Russian endings', () {
      expect(stemWord('надежда'), 'надежд');
      expect(stemWord('сердце'), 'сердц');
    });

    test('builds a safe FTS query', () {
      expect(buildFtsQuery(['надежд', 'мир']), 'надежд* OR мир*');
      expect(buildFtsQuery(['"', 'x']), '');
    });

    test('maps English concepts to the Russian index', () {
      expect(searchTerms('hope'), contains('надежд'));
      expect(
        searchTerms('love and grace'),
        containsAll(['любов', 'благодат']),
      );
      expect(searchTerms('holy spirit'), containsAll(['дух', 'свят']));
    });

    test('maps Chinese concepts to the Russian index', () {
      expect(searchTerms('盼望'), contains('надежд'));
      expect(searchTerms('耶稣'), containsAll(['иисус', 'христос']));
      expect(searchTerms('圣灵'), containsAll(['дух', 'свят']));
    });

    test('builds a Russian semantic query for non-Cyrillic input', () {
      expect(semanticQuery('hope'), 'надежда');
      expect(hasCyrillic('надежда'), isTrue);
      expect(hasCyrillic('hope'), isFalse);
    });
  });

  group('transpose', () {
    test('moves chords up by semitones', () {
      expect(transposeChord('G', 2), 'A');
      expect(transposeChord('Em', 2), 'F#m');
      expect(transposeChord('C7', 5), 'F7');
    });

    test('handles slash chords', () {
      expect(transposeChord('D/F#', 2), 'E/G#');
    });

    test('transposes a progression between keys', () {
      final result = transposeProgression(
        ['G', 'D', 'Em', 'C'],
        fromKey: 'G',
        toKey: 'A',
      );
      expect(result, ['A', 'E', 'F#m', 'D']);
    });

    test('keeps progression when keys are equal', () {
      final result = transposeProgression(['C', 'G'], fromKey: 'C', toKey: 'C');
      expect(result, ['C', 'G']);
    });
  });
}
