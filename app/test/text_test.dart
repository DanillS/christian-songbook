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

    test('keeps only Cyrillic search terms', () {
      expect(searchTerms('надежда и мир'), containsAll(['надежд', 'мир']));
      expect(searchTerms('hope'), isEmpty);
      expect(searchTerms('盼望'), isEmpty);
    });

    test('passes the Russian query to the dense encoder unchanged', () {
      expect(semanticQuery('надежда в трудный час'), 'надежда в трудный час');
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
