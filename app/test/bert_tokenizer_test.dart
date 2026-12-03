import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/search/bert_tokenizer.dart';

void main() {
  late BertTokenizer tokenizer;

  setUpAll(() {
    final vocab = File('assets/models/vocab.txt');
    expect(vocab.existsSync(), isTrue, reason: 'semantic model assets missing');
    tokenizer = BertTokenizer.fromVocab(vocab.readAsStringSync());
  });

  // Expected ids were produced by HuggingFace BertTokenizer with the same
  // vocab.txt (do_lower_case=false, do_basic_tokenize=true).
  final fixtures = <String, List<int>>{
    'Надежда в трудный час': [2, 42930, 314, 67095, 2146, 3],
    'Он жив! Он жив!': [2, 3280, 23025, 5, 3280, 23025, 5, 3],
    'Привет, мир! Это тест-проверка (2026).': [
      2, 51343, 16, 9311, 5, 5130, 32504, 17, 36641, 12, 6666, 1320, 13, 18, 3,
    ],
    '«Благодать» — это дар.': [2, 105, 43291, 1348, 117, 1, 2389, 1717, 18, 3],
    'ёжик в тумане': [2, 345, 52675, 314, 76936, 3],
    'test@example.com': [2, 3838, 36, 3093, 18, 632, 3],
    'мир_подчеркивание': [2, 9311, 67, 29793, 42289, 3],
  };

  test('matches HuggingFace WordPiece ids', () {
    fixtures.forEach((text, expected) {
      expect(tokenizer.encode(text), expected, reason: text);
    });
  });

  test('keeps case because the model vocab is case-sensitive', () {
    expect(tokenizer.encode('БОГ'), isNot(equals(tokenizer.encode('бог'))));
  });

  test('wraps and truncates to maxLength with [SEP]', () {
    final ids = tokenizer.encode('надежда в трудный час', maxLength: 4);
    expect(ids.length, 4);
    expect(ids.first, tokenizer.clsId);
    expect(ids.last, tokenizer.sepId);
  });

  test('vocabulary is fully loaded', () {
    expect(tokenizer.vocabSize, 83828);
    expect(tokenizer.unkId, 1);
  });
}
