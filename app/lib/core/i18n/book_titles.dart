/// Display names for the bundled hymn books, their languages and topic tags.
/// The catalogue stores canonical Russian titles, so presentation only has to
/// fall back to those values.
library;

/// Book titles are already stored in Russian in the catalogue.
String localizedBookTitle(String prefix, String fallback, String locale) =>
    fallback;

/// All remaining books are Russian.
String localizedLanguage(String code, String locale) =>
    code == 'ru' ? 'Русский' : code;

/// Tags are already stored in Russian in the catalogue.
String localizedTag(String title, String locale) => title;
