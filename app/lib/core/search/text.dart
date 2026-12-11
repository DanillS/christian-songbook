/// Lightweight Russian text utilities shared by search and indexing.
///
/// The catalogue and the interface are Russian-only.  Queries are normalized,
/// stripped of stopwords and lightly stemmed before they reach FTS5, TF-IDF and
/// the bundled rubert-tiny2 encoder.
library;

import 'dart:convert';

const Set<String> _stopwords = {
  'и',
  'в',
  'во',
  'не',
  'что',
  'он',
  'на',
  'я',
  'с',
  'со',
  'как',
  'а',
  'то',
  'все',
  'она',
  'так',
  'его',
  'но',
  'да',
  'ты',
  'к',
  'у',
  'же',
  'вы',
  'за',
  'бы',
  'по',
  'только',
  'ее',
  'мне',
  'было',
  'вот',
  'от',
  'меня',
  'еще',
  'нет',
  'о',
  'из',
  'ему',
  'теперь',
  'когда',
  'даже',
  'ну',
  'вдруг',
  'ли',
  'если',
  'уже',
  'или',
  'ни',
  'быть',
  'был',
  'него',
  'до',
  'вас',
  'нибудь',
  'опять',
  'уж',
  'вам',
  'ведь',
  'там',
  'потом',
  'себя',
  'ничего',
  'ей',
  'может',
  'они',
  'тут',
  'где',
  'есть',
  'надо',
  'ней',
  'для',
  'мы',
  'тебя',
  'их',
  'чем',
  'была',
  'сам',
  'чтоб',
  'без',
  'будто',
  'чего',
  'раз',
  'тоже',
  'себе',
  'под',
  'будет',
  'ж',
  'тогда',
  'кто',
  'этот',
  'того',
  'потому',
  'этого',
  'какой',
  'совсем',
  'ним',
  'здесь',
  'этом',
  'один',
  'почти',
  'мой',
  'тем',
  'чтобы',
  'нее',
  'были',
  'куда',
  'зачем',
  'всех',
  'никогда',
  'можно',
  'при',
  'наконец',
  'два',
  'об',
  'другой',
  'хоть',
  'после',
  'над',
  'больше',
  'тот',
  'через',
  'эти',
  'нас',
  'про',
  'всего',
  'них',
  'какая',
  'много',
  'разве',
  'три',
  'эту',
  'моя',
  'впрочем',
  'хорошо',
  'свою',
  'этой',
  'перед',
  'иногда',
  'лучше',
  'чуть',
  'том',
  'нельзя',
  'такой',
  'им',
  'более',
  'всегда',
  'конечно',
  'всю',
  'между',
};

const List<String> _suffixes = [
  'иями',
  'ями',
  'ами',
  'ией',
  'иям',
  'ием',
  'иях',
  'ов',
  'ев',
  'ий',
  'ый',
  'ая',
  'ое',
  'ые',
  'ие',
  'ую',
  'юю',
  'ей',
  'ой',
  'ем',
  'ом',
  'ам',
  'ям',
  'ах',
  'ях',
  'ия',
  'ью',
  'ию',
  'а',
  'я',
  'ы',
  'и',
  'е',
  'у',
  'ю',
  'о',
  'ь',
];

final RegExp _wordRe = RegExp(
  r'[a-zа-яё0-9]+',
  caseSensitive: false,
);
final RegExp _cyrillicRe = RegExp(r'[а-яё]', caseSensitive: false);

String normalizeText(String input) => input.toLowerCase().replaceAll('ё', 'е');

String stemWord(String word) {
  final w = normalizeText(word);
  for (final suffix in _suffixes) {
    if (w.length - suffix.length >= 4 && w.endsWith(suffix)) {
      return w.substring(0, w.length - suffix.length);
    }
  }
  return w;
}

bool _isCyrillic(String value) => _cyrillicRe.hasMatch(value);

List<String> tokenize(String input, {bool keepStopwords = false}) {
  final result = <String>[];
  for (final match in _wordRe.allMatches(normalizeText(input))) {
    final raw = match.group(0)!;
    if (raw.length < 2) continue;
    if (!keepStopwords && _stopwords.contains(raw)) continue;
    result.add(stemWord(raw));
  }
  return result;
}

/// Query tokens for FTS5 and TF-IDF.  Only Cyrillic words are searched, so a
/// stray Latin fragment never reaches the Russian index.
List<String> searchTerms(String input) {
  final result = <String>[];
  for (final token in tokenize(input)) {
    if (_isCyrillic(token)) result.add(token);
  }
  return result.toSet().toList();
}

/// Text passed to the dense encoder.  rubert-tiny2 understands Russian, so the
/// normalized query is used as is.
String semanticQuery(String input) => input;

/// Escapes a token for safe use in an FTS5 prefix query.
String ftsToken(String token) => token.replaceAll(RegExp('[^a-zа-я]'), '');

String buildFtsQuery(List<String> tokens) => tokens
    .map(ftsToken)
    .where((t) => t.length >= 2)
    .map((t) => '$t*')
    .join(' OR ');

String encodeTags(List<String> tags) => jsonEncode(tags);

List<String> decodeTags(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) return decoded.cast<String>();
  } on FormatException {
    // ignore malformed tag payloads
  }
  return raw.split('|');
}
