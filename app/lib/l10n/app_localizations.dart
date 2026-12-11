import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сборники христиан'**
  String get appTitle;

  /// No description provided for @navBooks.
  ///
  /// In ru, this message translates to:
  /// **'Сборники'**
  String get navBooks;

  /// No description provided for @navSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get navSearch;

  /// No description provided for @navFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get navFavorites;

  /// No description provided for @navSetlists.
  ///
  /// In ru, this message translates to:
  /// **'Подборки'**
  String get navSetlists;

  /// No description provided for @navMore.
  ///
  /// In ru, this message translates to:
  /// **'Ещё'**
  String get navMore;

  /// No description provided for @fabSuggest.
  ///
  /// In ru, this message translates to:
  /// **'Подобрать'**
  String get fabSuggest;

  /// No description provided for @settingsTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settingsTooltip;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @create.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get create;

  /// No description provided for @delete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get delete;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @close.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get close;

  /// No description provided for @all.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get all;

  /// No description provided for @system.
  ///
  /// In ru, this message translates to:
  /// **'Система'**
  String get system;

  /// No description provided for @booksTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сборники'**
  String get booksTitle;

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Название, строка, номер или смысл…'**
  String get searchHint;

  /// No description provided for @booksOpenError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть сборники'**
  String get booksOpenError;

  /// No description provided for @booksEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сборники не найдены'**
  String get booksEmptyTitle;

  /// No description provided for @booksEmptySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Обновите приложение или переустановите его.'**
  String get booksEmptySubtitle;

  /// No description provided for @booksIntro.
  ///
  /// In ru, this message translates to:
  /// **'Выберите сборник — тексты доступны офлайн.'**
  String get booksIntro;

  /// No description provided for @songsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =0{Нет песен} =1{1 песня} few{{count} песни} many{{count} песен} other{{count} песни}}'**
  String songsCount(int count);

  /// No description provided for @recentlyOpened.
  ///
  /// In ru, this message translates to:
  /// **'Недавно открытые'**
  String get recentlyOpened;

  /// No description provided for @recentEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Песни, которые вы открывали, появятся здесь.'**
  String get recentEmpty;

  /// No description provided for @recentTitle.
  ///
  /// In ru, this message translates to:
  /// **'Недавно открытые'**
  String get recentTitle;

  /// No description provided for @clearRecent.
  ///
  /// In ru, this message translates to:
  /// **'Очистить историю'**
  String get clearRecent;

  /// No description provided for @clearRecentBody.
  ///
  /// In ru, this message translates to:
  /// **'Удалить список недавно открытых песен?'**
  String get clearRecentBody;

  /// No description provided for @clearRecentDone.
  ///
  /// In ru, this message translates to:
  /// **'История очищена'**
  String get clearRecentDone;

  /// No description provided for @clearRecentEmpty.
  ///
  /// In ru, this message translates to:
  /// **'История уже пуста'**
  String get clearRecentEmpty;

  /// No description provided for @collectionFallback.
  ///
  /// In ru, this message translates to:
  /// **'Сборник'**
  String get collectionFallback;

  /// No description provided for @bookSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{prefix} · {count, plural, =1{1 песня} few{{count} песни} many{{count} песен} other{{count} песни}}'**
  String bookSubtitle(String prefix, int count);

  /// No description provided for @libraryOpenError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть сборник'**
  String get libraryOpenError;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Песен не найдено'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Снимите фильтр по теме или добавьте песни в каталог.'**
  String get libraryEmptySubtitle;

  /// No description provided for @searchTitle.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get searchTitle;

  /// No description provided for @searchSemanticHint.
  ///
  /// In ru, this message translates to:
  /// **'О чём песня? Например: надежда в трудный час'**
  String get searchSemanticHint;

  /// No description provided for @searchByMeaning.
  ///
  /// In ru, this message translates to:
  /// **'По смыслу'**
  String get searchByMeaning;

  /// No description provided for @searchStats.
  ///
  /// In ru, this message translates to:
  /// **'{count} · {ms} мс'**
  String searchStats(int count, String ms);

  /// No description provided for @searchEngineOnnx.
  ///
  /// In ru, this message translates to:
  /// **'Смысловой поиск (rubert-tiny2)'**
  String get searchEngineOnnx;

  /// No description provided for @searchEngineTfidf.
  ///
  /// In ru, this message translates to:
  /// **'Гибрид: слова + TF-IDF'**
  String get searchEngineTfidf;

  /// No description provided for @searchEngineLexical.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по словам'**
  String get searchEngineLexical;

  /// No description provided for @searchFailed.
  ///
  /// In ru, this message translates to:
  /// **'Поиск не удался'**
  String get searchFailed;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ищите словами или смыслом'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'«прощение», «пасха», «мир в сердце» или номер песни.\nПоиск работает полностью офлайн.'**
  String get searchEmptySubtitle;

  /// No description provided for @searchNoResults.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get searchNoResults;

  /// No description provided for @searchNoResultsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте другие слова или отключите поиск по смыслу.'**
  String get searchNoResultsSubtitle;

  /// No description provided for @favoritesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get favoritesTitle;

  /// No description provided for @favoritesReadError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка чтения избранного'**
  String get favoritesReadError;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пока пусто'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Отмечайте песни звёздочкой — они появятся здесь и будут доступны офлайн.'**
  String get favoritesEmptySubtitle;

  /// No description provided for @openBooks.
  ///
  /// In ru, this message translates to:
  /// **'Открыть сборники'**
  String get openBooks;

  /// No description provided for @setlistsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои подборки'**
  String get setlistsTitle;

  /// No description provided for @setlistsReadError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка чтения подборок'**
  String get setlistsReadError;

  /// No description provided for @setlistsEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подборок пока нет'**
  String get setlistsEmptyTitle;

  /// No description provided for @setlistsEmptySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Соберите порядок песен для служения: добавляйте песни из карточки песни или создайте подборку здесь.'**
  String get setlistsEmptySubtitle;

  /// No description provided for @createSetlist.
  ///
  /// In ru, this message translates to:
  /// **'Создать подборку'**
  String get createSetlist;

  /// No description provided for @newSetlist.
  ///
  /// In ru, this message translates to:
  /// **'Новая подборка'**
  String get newSetlist;

  /// No description provided for @setlistNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Например: Пасхальное служение'**
  String get setlistNameHint;

  /// No description provided for @setlistNameHintShort.
  ///
  /// In ru, this message translates to:
  /// **'Например: Воскресное служение'**
  String get setlistNameHintShort;

  /// No description provided for @copySetlist.
  ///
  /// In ru, this message translates to:
  /// **'Скопировать список'**
  String get copySetlist;

  /// No description provided for @setlistCopied.
  ///
  /// In ru, this message translates to:
  /// **'Список скопирован в буфер обмена'**
  String get setlistCopied;

  /// No description provided for @deleteSetlistTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить подборку?'**
  String get deleteSetlistTitle;

  /// No description provided for @deleteSetlistBody.
  ///
  /// In ru, this message translates to:
  /// **'«{title}» будет удалена с устройства. Песни останутся в каталоге.'**
  String deleteSetlistBody(String title);

  /// No description provided for @setlistReadError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка чтения подборки'**
  String get setlistReadError;

  /// No description provided for @setlistEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'В подборке пусто'**
  String get setlistEmptyTitle;

  /// No description provided for @setlistEmptySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Откройте песню и нажмите «Добавить в подборку».'**
  String get setlistEmptySubtitle;

  /// No description provided for @setlistFallback.
  ///
  /// In ru, this message translates to:
  /// **'Подборка'**
  String get setlistFallback;

  /// No description provided for @setlistAddTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить «{title}»'**
  String setlistAddTitle(String title);

  /// No description provided for @alreadyInSetlist.
  ///
  /// In ru, this message translates to:
  /// **'Эта песня уже есть в подборке'**
  String get alreadyInSetlist;

  /// No description provided for @addToSetlist.
  ///
  /// In ru, this message translates to:
  /// **'Добавить в подборку'**
  String get addToSetlist;

  /// No description provided for @setlistSongs.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =0{Нет песен} =1{1 песня} few{{count} песни} many{{count} песен} other{{count} песни}}'**
  String setlistSongs(int count);

  /// No description provided for @moreTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ещё'**
  String get moreTitle;

  /// No description provided for @appearance.
  ///
  /// In ru, this message translates to:
  /// **'Оформление'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In ru, this message translates to:
  /// **'Система'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get themeDark;

  /// No description provided for @serverSection.
  ///
  /// In ru, this message translates to:
  /// **'Сервер'**
  String get serverSection;

  /// No description provided for @serverDescription.
  ///
  /// In ru, this message translates to:
  /// **'Приложение работает офлайн. Сервер нужен только для синхронизации избранного и подборок и для отправки заявок редактору.'**
  String get serverDescription;

  /// No description provided for @apiAddress.
  ///
  /// In ru, this message translates to:
  /// **'Адрес API'**
  String get apiAddress;

  /// No description provided for @connectedAs.
  ///
  /// In ru, this message translates to:
  /// **'Подключено · {id}'**
  String connectedAs(String id);

  /// No description provided for @notConnected.
  ///
  /// In ru, this message translates to:
  /// **'Не подключено'**
  String get notConnected;

  /// No description provided for @lastSync.
  ///
  /// In ru, this message translates to:
  /// **'синк: {value}'**
  String lastSync(String value);

  /// No description provided for @connect.
  ///
  /// In ru, this message translates to:
  /// **'Подключить'**
  String get connect;

  /// No description provided for @sync.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизировать'**
  String get sync;

  /// No description provided for @serverConnected.
  ///
  /// In ru, this message translates to:
  /// **'Сервер подключён.'**
  String get serverConnected;

  /// No description provided for @syncDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово.'**
  String get syncDone;

  /// No description provided for @serverUrlRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите адрес сервера'**
  String get serverUrlRequired;

  /// No description provided for @serverUrlFirst.
  ///
  /// In ru, this message translates to:
  /// **'Сначала укажите адрес сервера'**
  String get serverUrlFirst;

  /// No description provided for @connectFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подключиться: {error}'**
  String connectFailed(String error);

  /// No description provided for @syncFailed.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка синхронизации: {error}'**
  String syncFailed(String error);

  /// No description provided for @mySubmissions.
  ///
  /// In ru, this message translates to:
  /// **'Мои заявки'**
  String get mySubmissions;

  /// No description provided for @noActiveSubmissions.
  ///
  /// In ru, this message translates to:
  /// **'Нет активных заявок'**
  String get noActiveSubmissions;

  /// No description provided for @queuedSubmissions.
  ///
  /// In ru, this message translates to:
  /// **'В очереди: {count}'**
  String queuedSubmissions(int count);

  /// No description provided for @localQueue.
  ///
  /// In ru, this message translates to:
  /// **'Локальная очередь'**
  String get localQueue;

  /// No description provided for @proposeSong.
  ///
  /// In ru, this message translates to:
  /// **'Предложить песню'**
  String get proposeSong;

  /// No description provided for @proposeSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Текст или перевод — редактор проверит'**
  String get proposeSubtitle;

  /// No description provided for @contentSection.
  ///
  /// In ru, this message translates to:
  /// **'Контент'**
  String get contentSection;

  /// No description provided for @statBooks.
  ///
  /// In ru, this message translates to:
  /// **'Сборников'**
  String get statBooks;

  /// No description provided for @statSongs.
  ///
  /// In ru, this message translates to:
  /// **'Песен'**
  String get statSongs;

  /// No description provided for @statStanzas.
  ///
  /// In ru, this message translates to:
  /// **'Куплетов'**
  String get statStanzas;

  /// No description provided for @statTags.
  ///
  /// In ru, this message translates to:
  /// **'Тем'**
  String get statTags;

  /// No description provided for @statFavorites.
  ///
  /// In ru, this message translates to:
  /// **'В избранном'**
  String get statFavorites;

  /// No description provided for @aboutTitle.
  ///
  /// In ru, this message translates to:
  /// **'О приложении'**
  String get aboutTitle;

  /// No description provided for @aboutBody.
  ///
  /// In ru, this message translates to:
  /// **'Приложение работает без интернета: тексты, поиск, избранное и подборки хранятся на устройстве. Поиск по смыслу считается локально (ONNX rubert-tiny2, с откатом на TF-IDF), без отправки данных в сеть.'**
  String get aboutBody;

  /// No description provided for @versionLabel.
  ///
  /// In ru, this message translates to:
  /// **'Версия'**
  String get versionLabel;

  /// No description provided for @schemaLabel.
  ///
  /// In ru, this message translates to:
  /// **'Схема данных'**
  String get schemaLabel;

  /// No description provided for @formatLabel.
  ///
  /// In ru, this message translates to:
  /// **'Формат'**
  String get formatLabel;

  /// No description provided for @formatValue.
  ///
  /// In ru, this message translates to:
  /// **'пакеты контента + локальная БД'**
  String get formatValue;

  /// No description provided for @updatesSection.
  ///
  /// In ru, this message translates to:
  /// **'Обновления'**
  String get updatesSection;

  /// No description provided for @checkUpdates.
  ///
  /// In ru, this message translates to:
  /// **'Проверить обновления'**
  String get checkUpdates;

  /// No description provided for @checkingUpdates.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем…'**
  String get checkingUpdates;

  /// No description provided for @upToDate.
  ///
  /// In ru, this message translates to:
  /// **'У вас последняя версия'**
  String get upToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Доступна версия {version}'**
  String updateAvailable(String version);

  /// No description provided for @updateAvailableBody.
  ///
  /// In ru, this message translates to:
  /// **'В новой версии {version} могут быть новые песни, ноты и исправления.'**
  String updateAvailableBody(String version);

  /// No description provided for @openRelease.
  ///
  /// In ru, this message translates to:
  /// **'Открыть страницу релиза'**
  String get openRelease;

  /// No description provided for @updateCheckFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить обновления: {error}'**
  String updateCheckFailed(String error);

  /// No description provided for @updateBanner.
  ///
  /// In ru, this message translates to:
  /// **'Доступно обновление {version}'**
  String updateBanner(String version);

  /// No description provided for @later.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get later;

  /// No description provided for @view.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get view;

  /// No description provided for @notesSection.
  ///
  /// In ru, this message translates to:
  /// **'Ноты'**
  String get notesSection;

  /// No description provided for @notesBundled.
  ///
  /// In ru, this message translates to:
  /// **'Встроенные ноты: {count} песен'**
  String notesBundled(int count);

  /// No description provided for @notesPacksHint.
  ///
  /// In ru, this message translates to:
  /// **'Ноты можно скачивать отдельными наборами, чтобы не увеличивать размер приложения.'**
  String get notesPacksHint;

  /// No description provided for @notesForBook.
  ///
  /// In ru, this message translates to:
  /// **'Ноты сборника «{book}»'**
  String notesForBook(String book);

  /// No description provided for @downloadNotes.
  ///
  /// In ru, this message translates to:
  /// **'Скачать ноты сборника'**
  String get downloadNotes;

  /// No description provided for @downloadSongNotes.
  ///
  /// In ru, this message translates to:
  /// **'Скачать ноты песни'**
  String get downloadSongNotes;

  /// No description provided for @downloadWholePack.
  ///
  /// In ru, this message translates to:
  /// **'Скачать весь сборник'**
  String get downloadWholePack;

  /// No description provided for @notesSongDownloading.
  ///
  /// In ru, this message translates to:
  /// **'Скачиваем ноты песни…'**
  String get notesSongDownloading;

  /// No description provided for @notesSongReady.
  ///
  /// In ru, this message translates to:
  /// **'Ноты песни доступны: {count}'**
  String notesSongReady(int count);

  /// No description provided for @notesSongAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Для этой песни скачано листов: {count}'**
  String notesSongAvailable(int count);

  /// No description provided for @noteImportTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ноты по ссылке'**
  String get noteImportTitle;

  /// No description provided for @noteImportHint.
  ///
  /// In ru, this message translates to:
  /// **'Откройте страницу с нотами (например, noty-bratstvo.org), скопируйте её адрес и вставьте сюда. Все PDF со страницы сохранятся на устройстве и будут доступны офлайн.'**
  String get noteImportHint;

  /// No description provided for @noteImportField.
  ///
  /// In ru, this message translates to:
  /// **'Адрес страницы или PDF'**
  String get noteImportField;

  /// No description provided for @noteImportAction.
  ///
  /// In ru, this message translates to:
  /// **'Импортировать'**
  String get noteImportAction;

  /// No description provided for @noteImporting.
  ///
  /// In ru, this message translates to:
  /// **'Скачиваем ноты…'**
  String get noteImporting;

  /// No description provided for @noteImportReady.
  ///
  /// In ru, this message translates to:
  /// **'Импортировано листов: {count}'**
  String noteImportReady(int count);

  /// No description provided for @noteImportAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Свои ноты: {count}'**
  String noteImportAvailable(int count);

  /// No description provided for @noteImportRemove.
  ///
  /// In ru, this message translates to:
  /// **'Удалить свои ноты'**
  String get noteImportRemove;

  /// No description provided for @noteImportRemoved.
  ///
  /// In ru, this message translates to:
  /// **'Свои ноты удалены'**
  String get noteImportRemoved;

  /// No description provided for @noteImportInvalidUrl.
  ///
  /// In ru, this message translates to:
  /// **'Введите полный адрес страницы или PDF-файла.'**
  String get noteImportInvalidUrl;

  /// No description provided for @noteImportNoPdf.
  ///
  /// In ru, this message translates to:
  /// **'На этой странице не найдено PDF. Откройте страницу с нотами и скопируйте её адрес.'**
  String get noteImportNoPdf;

  /// No description provided for @noteImportTooMany.
  ///
  /// In ru, this message translates to:
  /// **'На странице слишком много файлов. Вставьте ссылку на конкретную песню.'**
  String get noteImportTooMany;

  /// No description provided for @noteImportNotPdf.
  ///
  /// In ru, this message translates to:
  /// **'Ссылка ведёт не на PDF-файл.'**
  String get noteImportNotPdf;

  /// No description provided for @noteImportHttp.
  ///
  /// In ru, this message translates to:
  /// **'Сервер ответил ошибкой {code}. Попробуйте позже.'**
  String noteImportHttp(String code);

  /// No description provided for @noteImportError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось скачать ноты: {error}'**
  String noteImportError(String error);

  /// No description provided for @notesUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Ноты пока не опубликованы'**
  String get notesUnavailable;

  /// No description provided for @notesUnavailableBody.
  ///
  /// In ru, this message translates to:
  /// **'Для этого сборника редакция ещё не подготовила набор нот. Тексты и поиск работают офлайн.'**
  String get notesUnavailableBody;

  /// No description provided for @notesDownloading.
  ///
  /// In ru, this message translates to:
  /// **'Скачиваем ноты…'**
  String get notesDownloading;

  /// No description provided for @notesChecksumError.
  ///
  /// In ru, this message translates to:
  /// **'Файл нот скачался с ошибкой. Проверьте интернет и попробуйте снова.'**
  String get notesChecksumError;

  /// No description provided for @notesManageForSong.
  ///
  /// In ru, this message translates to:
  /// **'Ноты песни'**
  String get notesManageForSong;

  /// No description provided for @notesReady.
  ///
  /// In ru, this message translates to:
  /// **'Ноты доступны: {count}'**
  String notesReady(int count);

  /// No description provided for @notesDownloadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось скачать ноты: {error}'**
  String notesDownloadError(String error);

  /// No description provided for @notesManage.
  ///
  /// In ru, this message translates to:
  /// **'Управление нотами'**
  String get notesManage;

  /// No description provided for @songOpenError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть песню'**
  String get songOpenError;

  /// No description provided for @songNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Песня не найдена'**
  String get songNotFound;

  /// No description provided for @songNotFoundSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Возможно, каталог обновился. Вернитесь к списку.'**
  String get songNotFoundSubtitle;

  /// No description provided for @favoriteTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get favoriteTooltip;

  /// No description provided for @hideChords.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть аккорды'**
  String get hideChords;

  /// No description provided for @showChords.
  ///
  /// In ru, this message translates to:
  /// **'Показать аккорды'**
  String get showChords;

  /// No description provided for @openSheet.
  ///
  /// In ru, this message translates to:
  /// **'Открыть ноты'**
  String get openSheet;

  /// No description provided for @stageMode.
  ///
  /// In ru, this message translates to:
  /// **'Режим сцены'**
  String get stageMode;

  /// No description provided for @exitStageMode.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из режима сцены'**
  String get exitStageMode;

  /// No description provided for @sharePdf.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться PDF'**
  String get sharePdf;

  /// No description provided for @shareText.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться текстом'**
  String get shareText;

  /// No description provided for @copyLink.
  ///
  /// In ru, this message translates to:
  /// **'Скопировать ссылку'**
  String get copyLink;

  /// No description provided for @linkCopied.
  ///
  /// In ru, this message translates to:
  /// **'Ссылка скопирована'**
  String get linkCopied;

  /// No description provided for @biggerText.
  ///
  /// In ru, this message translates to:
  /// **'Крупнее текст'**
  String get biggerText;

  /// No description provided for @smallerText.
  ///
  /// In ru, this message translates to:
  /// **'Мельче текст'**
  String get smallerText;

  /// No description provided for @resetSize.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить размер'**
  String get resetSize;

  /// No description provided for @keyPicker.
  ///
  /// In ru, this message translates to:
  /// **'Тональность: {key}'**
  String keyPicker(String key);

  /// No description provided for @tempoBpm.
  ///
  /// In ru, this message translates to:
  /// **'{tempo} bpm'**
  String tempoBpm(int tempo);

  /// No description provided for @revertKey.
  ///
  /// In ru, this message translates to:
  /// **'вернуть {key}'**
  String revertKey(String key);

  /// No description provided for @notesChip.
  ///
  /// In ru, this message translates to:
  /// **'Ноты'**
  String get notesChip;

  /// No description provided for @refrain.
  ///
  /// In ru, this message translates to:
  /// **'ПРИПЕВ'**
  String get refrain;

  /// No description provided for @notesSheetTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ноты · {title}'**
  String notesSheetTitle(String title);

  /// No description provided for @sheetOpenError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть ноты'**
  String get sheetOpenError;

  /// No description provided for @pdfError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось собрать PDF: {error}'**
  String pdfError(String error);

  /// No description provided for @shareError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось поделиться: {error}'**
  String shareError(String error);

  /// No description provided for @songNotes.
  ///
  /// In ru, this message translates to:
  /// **'Заметки к песне'**
  String get songNotes;

  /// No description provided for @songNotesHint.
  ///
  /// In ru, this message translates to:
  /// **'Например: петь на 2-м куплете тише, вступление на гитаре…'**
  String get songNotesHint;

  /// No description provided for @songNotesSaved.
  ///
  /// In ru, this message translates to:
  /// **'Заметка сохранена'**
  String get songNotesSaved;

  /// No description provided for @performed.
  ///
  /// In ru, this message translates to:
  /// **'Отметить исполнение'**
  String get performed;

  /// No description provided for @performanceSaved.
  ///
  /// In ru, this message translates to:
  /// **'Исполнение записано'**
  String get performanceSaved;

  /// No description provided for @performanceHistory.
  ///
  /// In ru, this message translates to:
  /// **'История исполнений'**
  String get performanceHistory;

  /// No description provided for @noPerformances.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет записей об исполнении.'**
  String get noPerformances;

  /// No description provided for @performanceEntry.
  ///
  /// In ru, this message translates to:
  /// **'{date} · {key} · {tempo} bpm'**
  String performanceEntry(String date, String key, int tempo);

  /// No description provided for @keyOverride.
  ///
  /// In ru, this message translates to:
  /// **'Своя тональность'**
  String get keyOverride;

  /// No description provided for @tempoOverride.
  ///
  /// In ru, this message translates to:
  /// **'Свой темп'**
  String get tempoOverride;

  /// No description provided for @resetOverrides.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить настройки песни'**
  String get resetOverrides;

  /// No description provided for @autoscroll.
  ///
  /// In ru, this message translates to:
  /// **'Автопрокрутка'**
  String get autoscroll;

  /// No description provided for @autoscrollStart.
  ///
  /// In ru, this message translates to:
  /// **'Включить автопрокрутку'**
  String get autoscrollStart;

  /// No description provided for @autoscrollStop.
  ///
  /// In ru, this message translates to:
  /// **'Остановить автопрокрутку'**
  String get autoscrollStop;

  /// No description provided for @autoscrollSpeed.
  ///
  /// In ru, this message translates to:
  /// **'Скорость прокрутки'**
  String get autoscrollSpeed;

  /// No description provided for @stageKeepAwake.
  ///
  /// In ru, this message translates to:
  /// **'Не гасить экран'**
  String get stageKeepAwake;

  /// No description provided for @stageFullscreen.
  ///
  /// In ru, this message translates to:
  /// **'Полный экран'**
  String get stageFullscreen;

  /// No description provided for @publishSetlist.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться подборкой'**
  String get publishSetlist;

  /// No description provided for @setlistShared.
  ///
  /// In ru, this message translates to:
  /// **'Подборка отправлена в меню «Поделиться»'**
  String get setlistShared;

  /// No description provided for @audioUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Аудио недоступно: {error}'**
  String audioUnavailable(String error);

  /// No description provided for @listen.
  ///
  /// In ru, this message translates to:
  /// **'Слушать'**
  String get listen;

  /// No description provided for @pause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get pause;

  /// No description provided for @audioSpeed.
  ///
  /// In ru, this message translates to:
  /// **'Скорость'**
  String get audioSpeed;

  /// No description provided for @submissionsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои заявки'**
  String get submissionsTitle;

  /// No description provided for @syncTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизировать'**
  String get syncTooltip;

  /// No description provided for @propose.
  ///
  /// In ru, this message translates to:
  /// **'Предложить'**
  String get propose;

  /// No description provided for @serverNotConnectedBanner.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не подключён: заявки сохраняются на устройстве и отправятся после подключения в разделе «Ещё».'**
  String get serverNotConnectedBanner;

  /// No description provided for @configure.
  ///
  /// In ru, this message translates to:
  /// **'Настроить'**
  String get configure;

  /// No description provided for @submissionsReadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать заявки'**
  String get submissionsReadError;

  /// No description provided for @noSubmissionsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заявок пока нет'**
  String get noSubmissionsTitle;

  /// No description provided for @noSubmissionsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Предложите песню или перевод — редактор проверит и опубликует материал в каталоге.'**
  String get noSubmissionsSubtitle;

  /// No description provided for @proposeSongCta.
  ///
  /// In ru, this message translates to:
  /// **'Предложить песню'**
  String get proposeSongCta;

  /// No description provided for @submissionSyncFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось синхронизировать: {error}'**
  String submissionSyncFailed(String error);

  /// No description provided for @syncing.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация…'**
  String get syncing;

  /// No description provided for @typeSongText.
  ///
  /// In ru, this message translates to:
  /// **'Текст песни'**
  String get typeSongText;

  /// No description provided for @typeTranslation.
  ///
  /// In ru, this message translates to:
  /// **'Перевод'**
  String get typeTranslation;

  /// No description provided for @typeSheet.
  ///
  /// In ru, this message translates to:
  /// **'Ноты'**
  String get typeSheet;

  /// No description provided for @typeAudio.
  ///
  /// In ru, this message translates to:
  /// **'Аудио'**
  String get typeAudio;

  /// No description provided for @statusApproved.
  ///
  /// In ru, this message translates to:
  /// **'Опубликовано'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонено'**
  String get statusRejected;

  /// No description provided for @statusChanges.
  ///
  /// In ru, this message translates to:
  /// **'Нужны правки'**
  String get statusChanges;

  /// No description provided for @statusPending.
  ///
  /// In ru, this message translates to:
  /// **'На проверке'**
  String get statusPending;

  /// No description provided for @statusQueued.
  ///
  /// In ru, this message translates to:
  /// **'В очереди'**
  String get statusQueued;

  /// No description provided for @editorComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий редактора: {comment}'**
  String editorComment(String comment);

  /// No description provided for @newSubmission.
  ///
  /// In ru, this message translates to:
  /// **'Новая заявка'**
  String get newSubmission;

  /// No description provided for @submissionAuthorizedHint.
  ///
  /// In ru, this message translates to:
  /// **'Заявка уйдёт редактору после нажатия «Отправить».'**
  String get submissionAuthorizedHint;

  /// No description provided for @submissionOfflineHint.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не подключён: заявка сохранится на устройстве и отправится после подключения в разделе «Ещё».'**
  String get submissionOfflineHint;

  /// No description provided for @songTitleLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название песни'**
  String get songTitleLabel;

  /// No description provided for @songTitleHint.
  ///
  /// In ru, this message translates to:
  /// **'Например: Великий Бог'**
  String get songTitleHint;

  /// No description provided for @songTitleRequired.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get songTitleRequired;

  /// No description provided for @keyLabel.
  ///
  /// In ru, this message translates to:
  /// **'Тональность'**
  String get keyLabel;

  /// No description provided for @tagsLabel.
  ///
  /// In ru, this message translates to:
  /// **'Темы'**
  String get tagsLabel;

  /// No description provided for @tagsHint.
  ///
  /// In ru, this message translates to:
  /// **'хвала, воскресение, молитва'**
  String get tagsHint;

  /// No description provided for @tagsHelper.
  ///
  /// In ru, this message translates to:
  /// **'Через запятую — помогает поиску'**
  String get tagsHelper;

  /// No description provided for @lyricsLabel.
  ///
  /// In ru, this message translates to:
  /// **'Текст песни'**
  String get lyricsLabel;

  /// No description provided for @lyricsHint.
  ///
  /// In ru, this message translates to:
  /// **'Куплеты отделяйте пустой строкой.'**
  String get lyricsHint;

  /// No description provided for @lyricsRequired.
  ///
  /// In ru, this message translates to:
  /// **'Введите текст песни'**
  String get lyricsRequired;

  /// No description provided for @publishingNote.
  ///
  /// In ru, this message translates to:
  /// **'Публикуются только проверенные материалы. Указывайте автора и источник, если текст не ваш.'**
  String get publishingNote;

  /// No description provided for @saving.
  ///
  /// In ru, this message translates to:
  /// **'Сохраняем…'**
  String get saving;

  /// No description provided for @send.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get send;

  /// No description provided for @needStanza.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте хотя бы один куплет.'**
  String get needStanza;

  /// No description provided for @submitted.
  ///
  /// In ru, this message translates to:
  /// **'Заявка отправлена на проверку.'**
  String get submitted;

  /// No description provided for @savedOffline.
  ///
  /// In ru, this message translates to:
  /// **'Заявка сохранена. Отправится при следующей синхронизации.'**
  String get savedOffline;

  /// No description provided for @savedSyncFailed.
  ///
  /// In ru, this message translates to:
  /// **'Заявка сохранена, но синхронизация не удалась: {error}'**
  String savedSyncFailed(String error);

  /// No description provided for @saveFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить заявку: {error}'**
  String saveFailed(String error);

  /// No description provided for @updateNow.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get updateNow;

  /// No description provided for @notes.
  ///
  /// In ru, this message translates to:
  /// **'Ноты'**
  String get notes;

  /// No description provided for @settings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @syncNothing.
  ///
  /// In ru, this message translates to:
  /// **'Всё уже синхронизировано.'**
  String get syncNothing;

  /// No description provided for @syncResult.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизировано: {parts}.'**
  String syncResult(String parts);

  /// No description provided for @syncFavoritesUp.
  ///
  /// In ru, this message translates to:
  /// **'избранное ↑{count}'**
  String syncFavoritesUp(int count);

  /// No description provided for @syncFavoritesDown.
  ///
  /// In ru, this message translates to:
  /// **'избранное ↓{count}'**
  String syncFavoritesDown(int count);

  /// No description provided for @syncSetlistsUp.
  ///
  /// In ru, this message translates to:
  /// **'подборки ↑{count}'**
  String syncSetlistsUp(int count);

  /// No description provided for @syncSetlistsDown.
  ///
  /// In ru, this message translates to:
  /// **'подборки ↓{count}'**
  String syncSetlistsDown(int count);

  /// No description provided for @syncSubmissionsUp.
  ///
  /// In ru, this message translates to:
  /// **'заявки ↑{count}'**
  String syncSubmissionsUp(int count);

  /// No description provided for @serverNoToken.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не вернул токен'**
  String get serverNoToken;

  /// No description provided for @authRequired.
  ///
  /// In ru, this message translates to:
  /// **'Требуется вход'**
  String get authRequired;

  /// No description provided for @preferencesSaved.
  ///
  /// In ru, this message translates to:
  /// **'Настройки песни сохранены'**
  String get preferencesSaved;

  /// No description provided for @openNotes.
  ///
  /// In ru, this message translates to:
  /// **'Открыть ноты'**
  String get openNotes;

  /// No description provided for @notesCount.
  ///
  /// In ru, this message translates to:
  /// **'Ноты · {count}'**
  String notesCount(int count);

  /// No description provided for @stageSpeed.
  ///
  /// In ru, this message translates to:
  /// **'Скорость: {value}'**
  String stageSpeed(String value);

  /// No description provided for @performanceMark.
  ///
  /// In ru, this message translates to:
  /// **'Отметить исполнение'**
  String get performanceMark;

  /// No description provided for @noteEditorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Личная заметка'**
  String get noteEditorTitle;

  /// No description provided for @noteEditorHint.
  ///
  /// In ru, this message translates to:
  /// **'Слова, аккорды, комментарии…'**
  String get noteEditorHint;

  /// No description provided for @shareSong.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться текстом'**
  String get shareSong;

  /// No description provided for @saveSongSettings.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить тональность и темп'**
  String get saveSongSettings;

  /// No description provided for @chordsLabel.
  ///
  /// In ru, this message translates to:
  /// **'Аккорды'**
  String get chordsLabel;

  /// No description provided for @offlineVersion.
  ///
  /// In ru, this message translates to:
  /// **'офлайн-версия'**
  String get offlineVersion;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
