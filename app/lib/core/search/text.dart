/// Lightweight multilingual text utilities shared by search and indexing.
///
/// The catalogue itself is Russian/Ukrainian/Romanian/Ossetian, while the UI
/// and the query can be English or Chinese.  Latin and CJK queries are mapped
/// to Russian concept words before they reach FTS5 and TF-IDF; the bundled
/// rubert-tiny2 model is used only as a re-ranker and is fed the expanded
/// Russian phrase, so it never has to understand the original language.
library;

import 'dart:convert';

const Set<String> _stopwords = {
  'и', 'в', 'во', 'не', 'что', 'он', 'на', 'я', 'с', 'со', 'как', 'а', 'то',
  'все', 'она', 'так', 'его', 'но', 'да', 'ты', 'к', 'у', 'же', 'вы', 'за',
  'бы', 'по', 'только', 'ее', 'мне', 'было', 'вот', 'от', 'меня', 'еще',
  'нет', 'о', 'из', 'ему', 'теперь', 'когда', 'даже', 'ну', 'вдруг', 'ли',
  'если', 'уже', 'или', 'ни', 'быть', 'был', 'него', 'до', 'вас', 'нибудь',
  'опять', 'уж', 'вам', 'ведь', 'там', 'потом', 'себя', 'ничего', 'ей',
  'может', 'они', 'тут', 'где', 'есть', 'надо', 'ней', 'для', 'мы', 'тебя',
  'их', 'чем', 'была', 'сам', 'чтоб', 'без', 'будто', 'чего', 'раз', 'тоже',
  'себе', 'под', 'будет', 'ж', 'тогда', 'кто', 'этот', 'того', 'потому',
  'этого', 'какой', 'совсем', 'ним', 'здесь', 'этом', 'один', 'почти',
  'мой', 'тем', 'чтобы', 'нее', 'были', 'куда', 'зачем', 'всех', 'никогда',
  'можно', 'при', 'наконец', 'два', 'об', 'другой', 'хоть', 'после', 'над',
  'больше', 'тот', 'через', 'эти', 'нас', 'про', 'всего', 'них', 'какая',
  'много', 'разве', 'три', 'эту', 'моя', 'впрочем', 'хорошо', 'свою',
  'этой', 'перед', 'иногда', 'лучше', 'чуть', 'том', 'нельзя', 'такой',
  'им', 'более', 'всегда', 'конечно', 'всю', 'между',
  'the', 'a', 'an', 'and', 'or', 'of', 'to', 'in', 'on', 'for', 'with',
  'my', 'me', 'is', 'are', 'be', 'was', 'were', 'i', 'you', 'he', 'she',
  'it', 'we', 'they', 'his', 'her', 'our', 'your', 'their', 'this', 'that',
  'at', 'by', 'from', 'as', 'so', 'but', 'not', 'no', 'do', 'does', 'did',
};

const List<String> _suffixes = [
  'иями', 'ями', 'ами', 'ией', 'иям', 'ием', 'иях', 'ов', 'ев', 'ий', 'ый',
  'ая', 'ое', 'ые', 'ие', 'ую', 'юю', 'ей', 'ой', 'ем', 'ом', 'ам', 'ям',
  'ах', 'ях', 'ия', 'ью', 'ию', 'а', 'я', 'ы', 'и', 'е', 'у', 'ю', 'о', 'ь',
];

final RegExp _wordRe = RegExp(
  r'[a-zа-яё0-9\u4e00-\u9fff]+',
  caseSensitive: false,
);
final RegExp _latinWordRe = RegExp(r'[a-z]+', caseSensitive: false);
final RegExp _cjkRe = RegExp(r'[\u4e00-\u9fff]');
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
    if (raw.length < 2 && !_cjkRe.hasMatch(raw)) continue;
    if (!keepStopwords && _stopwords.contains(raw)) continue;
    result.add(stemWord(raw));
  }
  return result;
}

/// English/Chinese expressions mapped to the Russian wording used by the
/// catalogue.  Values are full Russian words; [searchTerms] stems them before
/// they reach the index.
const Map<String, List<String>> _concepts = {
  // English
  'god': ['бог'],
  'lord': ['господь'],
  'jesus': ['иисус', 'христос'],
  'christ': ['христос'],
  'savior': ['спаситель', 'спасение'],
  'saviour': ['спаситель', 'спасение'],
  'salvation': ['спасение'],
  'save': ['спаси', 'спасение'],
  'saved': ['спасённый'],
  'love': ['любовь'],
  'loving': ['любовь'],
  'hope': ['надежда'],
  'faith': ['вера'],
  'believe': ['верить'],
  'grace': ['благодать'],
  'mercy': ['милость'],
  'forgive': ['прощение', 'простить'],
  'forgiveness': ['прощение'],
  'prayer': ['молитва'],
  'pray': ['молитва', 'молиться'],
  'peace': ['мир', 'покой'],
  'joy': ['радость'],
  'happy': ['радость'],
  'cross': ['крест'],
  'blood': ['кровь'],
  'sin': ['грех'],
  'heaven': ['небо', 'небеса'],
  'heavenly': ['небесный'],
  'holy': ['святой'],
  'spirit': ['дух'],
  'church': ['церковь'],
  'praise': ['хвала', 'прославление'],
  'worship': ['поклонение'],
  'glory': ['слава'],
  'light': ['свет'],
  'life': ['жизнь'],
  'death': ['смерть'],
  'resurrection': ['воскресение'],
  'risen': ['воскрес'],
  'christmas': ['рождество'],
  'easter': ['пасха'],
  'baptism': ['крещение'],
  'wedding': ['бракосочетание'],
  'funeral': ['погребение'],
  'comfort': ['утешение'],
  'strength': ['сила'],
  'hope in god': ['надежда', 'бог'],
  'holy spirit': ['дух', 'святой'],
  'second coming': ['второе', 'пришествие'],
  'jesus christ': ['иисус', 'христос'],
  'heavenly father': ['небесный', 'отец'],
  'good shepherd': ['пастырь'],
  'new year': ['новый', 'год'],
  'word of god': ['слово', 'бог'],
  'lamb of god': ['агнец', 'бог'],
  // Simplified Chinese
  '神': ['бог'],
  '上帝': ['бог'],
  '主': ['господь'],
  '耶稣': ['иисус', 'христос'],
  '基督': ['христос'],
  '救主': ['спаситель'],
  '救恩': ['спасение'],
  '拯救': ['спасение'],
  '爱': ['любовь'],
  '慈爱': ['любовь', 'милость'],
  '盼望': ['надежда'],
  '希望': ['надежда'],
  '信心': ['вера'],
  '相信': ['верить'],
  '恩典': ['благодать'],
  '怜悯': ['милость'],
  '赦免': ['прощение'],
  '祷告': ['молитва'],
  '祈祷': ['молитва'],
  '平安': ['мир', 'покой'],
  '喜乐': ['радость'],
  '十字架': ['крест'],
  '宝血': ['кровь'],
  '罪': ['грех'],
  '天堂': ['небо', 'небеса'],
  '天家': ['небеса'],
  '圣洁': ['святой'],
  '圣灵': ['дух', 'святой'],
  '教会': ['церковь'],
  '赞美': ['хвала', 'прославление'],
  '敬拜': ['поклонение'],
  '荣耀': ['слава'],
  '光': ['свет'],
  '生命': ['жизнь'],
  '死亡': ['смерть'],
  '复活': ['воскресение'],
  '圣诞': ['рождество'],
  '复活节': ['пасха'],
  '洗礼': ['крещение'],
  '婚礼': ['бракосочетание'],
  '安慰': ['утешение'],
  '力量': ['сила'],
  '好牧人': ['пастырь'],
  '新年': ['новый', 'год'],
};

Iterable<String> _englishVariants(String word) sync* {
  yield word;
  if (word.endsWith("'s")) yield word.substring(0, word.length - 2);
  if (word.endsWith('ies') && word.length > 4) {
    yield '${word.substring(0, word.length - 3)}y';
  }
  if (word.endsWith('es') && word.length > 3) {
    yield word.substring(0, word.length - 2);
  }
  if (word.endsWith('s') && word.length > 3) {
    yield word.substring(0, word.length - 1);
  }
  if (word.endsWith('ing') && word.length > 5) {
    yield word.substring(0, word.length - 3);
  }
  if (word.endsWith('ed') && word.length > 4) {
    yield word.substring(0, word.length - 2);
  }
}

/// Russian concepts implied by an English or Chinese query.
List<String> conceptExpansion(String input) {
  final normalized = normalizeText(input);
  final found = <String>[];
  for (final match in _latinWordRe.allMatches(normalized)) {
    for (final variant in _englishVariants(match.group(0)!)) {
      final values = _concepts[variant];
      if (values != null) found.addAll(values);
    }
  }
  for (final entry in _concepts.entries) {
    final key = entry.key;
    if (key.contains(' ') && !_cjkRe.hasMatch(key) && normalized.contains(key)) {
      found.addAll(entry.value);
    }
  }
  for (final entry in _concepts.entries) {
    if (_cjkRe.hasMatch(entry.key) && normalized.contains(entry.key)) {
      found.addAll(entry.value);
    }
  }
  return found.toSet().toList();
}

/// Query tokens for FTS5 and TF-IDF.  Cyrillic words are stemmed as before;
/// Latin/CJK fragments are replaced by their Russian concept expansion so the
/// existing Russian index keeps working without a second language model.
List<String> searchTerms(String input) {
  final result = <String>[];
  for (final token in tokenize(input)) {
    if (_isCyrillic(token)) result.add(token);
  }
  for (final word in conceptExpansion(input)) {
    for (final token in tokenize(word, keepStopwords: true)) {
      if (_isCyrillic(token)) result.add(token);
    }
  }
  return result.toSet().toList();
}

/// Text passed to the dense encoder.  The bundled rubert-tiny2 model only
/// understands Russian, so non-Cyrillic queries are replaced by their mapped
/// Russian concepts; pure Russian queries are used unchanged.
String semanticQuery(String input) {
  final expansions = conceptExpansion(input);
  if (expansions.isEmpty) return input;
  return expansions.join(' ');
}

bool hasCyrillic(String input) => _isCyrillic(input);

/// Escapes a token for safe use in an FTS5 prefix query.
String ftsToken(String token) => token.replaceAll(RegExp('[^a-zа-я]'), '');

String buildFtsQuery(List<String> tokens) =>
    tokens.map(ftsToken).where((t) => t.length >= 2).map((t) => '$t*').join(' OR ');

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
