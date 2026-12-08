/// Localized display names for the bundled hymn books, their languages and
/// topic tags.  The source catalogue stores canonical Russian/Ukrainian titles;
/// this layer only affects presentation and never rewrites the database.
library;

const Map<String, Map<String, String>> _bookTitles = {
  'PV': {
    'ru': 'Песнь Возрождения',
    'en': 'Song of Revival',
    'zh': '复兴之歌',
  },
  'PU': {
    'ru': 'Прекрасный удел',
    'en': 'A Beautiful Inheritance',
    'zh': '美好的产业',
  },
  'TS': {
    'ru': 'Тебе пою о мой Спаситель',
    'en': 'I Sing to You, My Saviour',
    'zh': '我歌颂你，我的救主',
  },
  'DH': {
    'ru': 'Держись Христа',
    'en': 'Hold Fast to Christ',
    'zh': '坚守基督',
  },
  'PY': {
    'ru': 'Песни Юности. Том 1',
    'en': 'Songs of Youth, Vol. 1',
    'zh': '青年之歌 第一卷',
  },
  'YI': {
    'ru': 'Юность Иисусу',
    'en': 'Youth for Jesus',
    'zh': '青春献耶稣',
  },
  'TG': {
    'ru': 'Тукэ гилябарав Дэйвла',
    'en': 'Tuke Gilyabarav Dayvla',
    'zh': '图凯·吉利亚巴拉夫·达伊夫拉',
  },
  'NG': {
    'ru': 'Нэйвэ гиля',
    'en': 'Nayve Gilya',
    'zh': '奈韦·吉利亚',
  },
  'UL': {
    'ru': 'Утро жизни',
    'en': 'Morning of Life',
    'zh': '生命之晨',
  },
  'PS': {
    'ru': 'Пісні спасенних',
    'en': 'Songs of the Saved',
    'zh': '得救者之歌',
  },
  'RC': {
    'ru': 'Razele Cerului',
    'en': 'Rays of Heaven',
    'zh': '天堂之光',
  },
  'MD': {
    'ru': 'Мої джерела - у Христі',
    'en': 'My Springs Are in Christ',
    'zh': '我的泉源在基督里',
  },
  'OS': {
    'ru': 'Осетинский сборник',
    'en': 'Ossetian Collection',
    'zh': '奥塞梯诗歌集',
  },
};

const Map<String, Map<String, String>> _languages = {
  'ru': {'ru': 'Русский', 'en': 'Russian', 'zh': '俄语'},
  'uk': {'ru': 'Украинский', 'en': 'Ukrainian', 'zh': '乌克兰语'},
  'ro': {'ru': 'Румынский', 'en': 'Romanian', 'zh': '罗马尼亚语'},
  'os': {'ru': 'Осетинский', 'en': 'Ossetian', 'zh': '奥塞梯语'},
};

const Map<String, Map<String, String>> _tags = {
  'Божия любовь и величие': {
    'en': 'God’s love and greatness',
    'zh': '神的爱与伟大',
  },
  'Бракосочетание': {'en': 'Wedding', 'zh': '婚礼'},
  'В конце собрания': {'en': 'Closing', 'zh': '聚会结束'},
  'В начале собрания': {'en': 'Opening', 'zh': '聚会开始'},
  'Вознесение': {'en': 'Ascension', 'zh': '升天'},
  'Второе пришествие Христа': {
    'en': 'Second coming of Christ',
    'zh': '基督再来',
  },
  'Для новообращённых': {'en': 'New believers', 'zh': '初信者'},
  'Жатвенные': {'en': 'Harvest', 'zh': '收割'},
  'Молитвенные': {'en': 'Prayer', 'zh': '祷告'},
  'На крещение': {'en': 'Baptism', 'zh': '受洗'},
  'Небесные обители': {'en': 'Heavenly homes', 'zh': '天上居所'},
  'Новый год': {'en': 'New Year', 'zh': '新年'},
  'О Библии': {'en': 'The Bible', 'zh': '圣经'},
  'О Духе Святом': {'en': 'The Holy Spirit', 'zh': '圣灵'},
  'О Церкви': {'en': 'The Church', 'zh': '教会'},
  'Пасхальные': {'en': 'Easter', 'zh': '复活节'},
  'Погребение': {'en': 'Funeral', 'zh': '安息礼拜'},
  'Приветственные и прощальные': {
    'en': 'Welcome and farewell',
    'zh': '欢迎与送别',
  },
  'Призыв к покаянию': {'en': 'Call to repentance', 'zh': '悔改呼召'},
  'Призыв к труду': {'en': 'Call to service', 'zh': '服事呼召'},
  'Разные праздники': {'en': 'Other holidays', 'zh': '其他节日'},
  'Рождество': {'en': 'Christmas', 'zh': '圣诞节'},
  'Рукоположение': {'en': 'Ordination', 'zh': '按立'},
  'Страдания Христа': {'en': 'Sufferings of Christ', 'zh': '基督受难'},
  'Утешение и ободрение': {'en': 'Comfort and encouragement', 'zh': '安慰与鼓励'},
  'Хвала и благодарение': {'en': 'Praise and thanksgiving', 'zh': '赞美与感恩'},
  'Христианская жизнь': {'en': 'Christian life', 'zh': '基督徒生活'},
  'Христианская семья': {'en': 'Christian family', 'zh': '基督徒家庭'},
};

String _pick(Map<String, String> values, String locale, String fallback) =>
    values[locale] ?? values['en'] ?? fallback;

/// Localized book title for [prefix] (PV, PU, …). Falls back to the stored
/// title when an unknown book is present.
String localizedBookTitle(String prefix, String fallback, String locale) {
  final values = _bookTitles[prefix.toUpperCase()];
  return values == null ? fallback : _pick(values, locale, fallback);
}

String localizedLanguage(String code, String locale) {
  final values = _languages[code];
  return values == null ? code : _pick(values, locale, code);
}

String localizedTag(String title, String locale) {
  final values = _tags[title];
  return values == null ? title : _pick(values, locale, title);
}
