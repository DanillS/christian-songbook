// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Сборники христиан';

  @override
  String get navBooks => 'Сборники';

  @override
  String get navSearch => 'Поиск';

  @override
  String get navFavorites => 'Избранное';

  @override
  String get navSetlists => 'Подборки';

  @override
  String get navMore => 'Ещё';

  @override
  String get fabSuggest => 'Подобрать';

  @override
  String get settingsTooltip => 'Настройки';

  @override
  String get cancel => 'Отмена';

  @override
  String get create => 'Создать';

  @override
  String get delete => 'Удалить';

  @override
  String get retry => 'Повторить';

  @override
  String get save => 'Сохранить';

  @override
  String get close => 'Закрыть';

  @override
  String get all => 'Все';

  @override
  String get system => 'Система';

  @override
  String get booksTitle => 'Сборники';

  @override
  String get searchHint => 'Название, строка, номер или смысл…';

  @override
  String get booksOpenError => 'Не удалось открыть сборники';

  @override
  String get booksEmptyTitle => 'Сборники не найдены';

  @override
  String get booksEmptySubtitle =>
      'Обновите приложение или переустановите его.';

  @override
  String get booksIntro => 'Выберите сборник — тексты доступны офлайн.';

  @override
  String songsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '1 песня',
      zero: 'Нет песен',
    );
    return '$_temp0';
  }

  @override
  String get recentlyOpened => 'Недавно открытые';

  @override
  String get recentEmpty => 'Песни, которые вы открывали, появятся здесь.';

  @override
  String get recentTitle => 'Недавно открытые';

  @override
  String get clearRecent => 'Очистить историю';

  @override
  String get clearRecentBody => 'Удалить список недавно открытых песен?';

  @override
  String get clearRecentDone => 'История очищена';

  @override
  String get clearRecentEmpty => 'История уже пуста';

  @override
  String get collectionFallback => 'Сборник';

  @override
  String bookSubtitle(String prefix, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '1 песня',
    );
    return '$prefix · $_temp0';
  }

  @override
  String get libraryOpenError => 'Не удалось открыть сборник';

  @override
  String get libraryEmptyTitle => 'Песен не найдено';

  @override
  String get libraryEmptySubtitle =>
      'Снимите фильтр по теме или добавьте песни в каталог.';

  @override
  String get searchTitle => 'Поиск';

  @override
  String get searchSemanticHint =>
      'О чём песня? Например: надежда в трудный час';

  @override
  String get searchByMeaning => 'По смыслу';

  @override
  String searchStats(int count, String ms) {
    return '$count · $ms мс';
  }

  @override
  String get searchEngineOnnx => 'Смысловой поиск (rubert-tiny2)';

  @override
  String get searchEngineTfidf => 'Гибрид: слова + TF-IDF';

  @override
  String get searchEngineLexical => 'Поиск по словам';

  @override
  String get searchFailed => 'Поиск не удался';

  @override
  String get searchEmptyTitle => 'Ищите словами или смыслом';

  @override
  String get searchEmptySubtitle =>
      '«прощение», «пасха», «мир в сердце» или номер песни.\nПоиск работает полностью офлайн.';

  @override
  String get searchNoResults => 'Ничего не найдено';

  @override
  String get searchNoResultsSubtitle =>
      'Попробуйте другие слова или отключите поиск по смыслу.';

  @override
  String get favoritesTitle => 'Избранное';

  @override
  String get favoritesReadError => 'Ошибка чтения избранного';

  @override
  String get favoritesEmptyTitle => 'Пока пусто';

  @override
  String get favoritesEmptySubtitle =>
      'Отмечайте песни звёздочкой — они появятся здесь и будут доступны офлайн.';

  @override
  String get openBooks => 'Открыть сборники';

  @override
  String get setlistsTitle => 'Мои подборки';

  @override
  String get setlistsReadError => 'Ошибка чтения подборок';

  @override
  String get setlistsEmptyTitle => 'Подборок пока нет';

  @override
  String get setlistsEmptySubtitle =>
      'Соберите порядок песен для служения: добавляйте песни из карточки песни или создайте подборку здесь.';

  @override
  String get createSetlist => 'Создать подборку';

  @override
  String get newSetlist => 'Новая подборка';

  @override
  String get setlistNameHint => 'Например: Пасхальное служение';

  @override
  String get setlistNameHintShort => 'Например: Воскресное служение';

  @override
  String get copySetlist => 'Скопировать список';

  @override
  String get setlistCopied => 'Список скопирован в буфер обмена';

  @override
  String get deleteSetlistTitle => 'Удалить подборку?';

  @override
  String deleteSetlistBody(String title) {
    return '«$title» будет удалена с устройства. Песни останутся в каталоге.';
  }

  @override
  String get setlistReadError => 'Ошибка чтения подборки';

  @override
  String get setlistEmptyTitle => 'В подборке пусто';

  @override
  String get setlistEmptySubtitle =>
      'Откройте песню и нажмите «Добавить в подборку».';

  @override
  String get setlistFallback => 'Подборка';

  @override
  String setlistAddTitle(String title) {
    return 'Добавить «$title»';
  }

  @override
  String get alreadyInSetlist => 'Эта песня уже есть в подборке';

  @override
  String get addToSetlist => 'Добавить в подборку';

  @override
  String setlistSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '1 песня',
      zero: 'Нет песен',
    );
    return '$_temp0';
  }

  @override
  String get moreTitle => 'Ещё';

  @override
  String get appearance => 'Оформление';

  @override
  String get themeSystem => 'Система';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get serverSection => 'Сервер';

  @override
  String get serverDescription =>
      'Приложение работает офлайн. Сервер нужен только для синхронизации избранного и подборок и для отправки заявок редактору.';

  @override
  String get apiAddress => 'Адрес API';

  @override
  String connectedAs(String id) {
    return 'Подключено · $id';
  }

  @override
  String get notConnected => 'Не подключено';

  @override
  String lastSync(String value) {
    return 'синк: $value';
  }

  @override
  String get connect => 'Подключить';

  @override
  String get sync => 'Синхронизировать';

  @override
  String get serverConnected => 'Сервер подключён.';

  @override
  String get syncDone => 'Готово.';

  @override
  String get serverUrlRequired => 'Укажите адрес сервера';

  @override
  String get serverUrlFirst => 'Сначала укажите адрес сервера';

  @override
  String connectFailed(String error) {
    return 'Не удалось подключиться: $error';
  }

  @override
  String syncFailed(String error) {
    return 'Ошибка синхронизации: $error';
  }

  @override
  String get mySubmissions => 'Мои заявки';

  @override
  String get noActiveSubmissions => 'Нет активных заявок';

  @override
  String queuedSubmissions(int count) {
    return 'В очереди: $count';
  }

  @override
  String get localQueue => 'Локальная очередь';

  @override
  String get proposeSong => 'Предложить песню';

  @override
  String get proposeSubtitle => 'Текст или перевод — редактор проверит';

  @override
  String get contentSection => 'Контент';

  @override
  String get statBooks => 'Сборников';

  @override
  String get statSongs => 'Песен';

  @override
  String get statStanzas => 'Куплетов';

  @override
  String get statTags => 'Тем';

  @override
  String get statFavorites => 'В избранном';

  @override
  String get aboutTitle => 'О приложении';

  @override
  String get aboutBody =>
      'Приложение работает без интернета: тексты, поиск, избранное и подборки хранятся на устройстве. Поиск по смыслу считается локально (ONNX rubert-tiny2, с откатом на TF-IDF), без отправки данных в сеть.';

  @override
  String get versionLabel => 'Версия';

  @override
  String get schemaLabel => 'Схема данных';

  @override
  String get formatLabel => 'Формат';

  @override
  String get formatValue => 'пакеты контента + локальная БД';

  @override
  String get updatesSection => 'Обновления';

  @override
  String get checkUpdates => 'Проверить обновления';

  @override
  String get checkingUpdates => 'Проверяем…';

  @override
  String get upToDate => 'У вас последняя версия';

  @override
  String updateAvailable(String version) {
    return 'Доступна версия $version';
  }

  @override
  String updateAvailableBody(String version) {
    return 'В новой версии $version могут быть новые песни, ноты и исправления.';
  }

  @override
  String get openRelease => 'Открыть страницу релиза';

  @override
  String updateCheckFailed(String error) {
    return 'Не удалось проверить обновления: $error';
  }

  @override
  String updateBanner(String version) {
    return 'Доступно обновление $version';
  }

  @override
  String get later => 'Позже';

  @override
  String get view => 'Открыть';

  @override
  String get notesSection => 'Ноты';

  @override
  String notesBundled(int count) {
    return 'Встроенные ноты: $count песен';
  }

  @override
  String get notesPacksHint =>
      'Ноты можно скачивать отдельными наборами, чтобы не увеличивать размер приложения.';

  @override
  String notesForBook(String book) {
    return 'Ноты сборника «$book»';
  }

  @override
  String get downloadNotes => 'Скачать ноты сборника';

  @override
  String get downloadSongNotes => 'Скачать ноты песни';

  @override
  String get downloadWholePack => 'Скачать весь сборник';

  @override
  String get notesSongDownloading => 'Скачиваем ноты песни…';

  @override
  String notesSongReady(int count) {
    return 'Ноты песни доступны: $count';
  }

  @override
  String notesSongAvailable(int count) {
    return 'Для этой песни скачано листов: $count';
  }

  @override
  String get noteImportTitle => 'Ноты по ссылке';

  @override
  String get noteImportHint =>
      'Откройте страницу с нотами (например, noty-bratstvo.org), скопируйте её адрес и вставьте сюда. Все PDF со страницы сохранятся на устройстве и будут доступны офлайн.';

  @override
  String get noteImportField => 'Адрес страницы или PDF';

  @override
  String get noteImportAction => 'Импортировать';

  @override
  String get noteImporting => 'Скачиваем ноты…';

  @override
  String noteImportReady(int count) {
    return 'Импортировано листов: $count';
  }

  @override
  String noteImportAvailable(int count) {
    return 'Свои ноты: $count';
  }

  @override
  String get noteImportRemove => 'Удалить свои ноты';

  @override
  String get noteImportRemoved => 'Свои ноты удалены';

  @override
  String get noteImportInvalidUrl =>
      'Введите полный адрес страницы или PDF-файла.';

  @override
  String get noteImportNoPdf =>
      'На этой странице не найдено PDF. Откройте страницу с нотами и скопируйте её адрес.';

  @override
  String get noteImportTooMany =>
      'На странице слишком много файлов. Вставьте ссылку на конкретную песню.';

  @override
  String get noteImportNotPdf => 'Ссылка ведёт не на PDF-файл.';

  @override
  String noteImportHttp(String code) {
    return 'Сервер ответил ошибкой $code. Попробуйте позже.';
  }

  @override
  String noteImportError(String error) {
    return 'Не удалось скачать ноты: $error';
  }

  @override
  String get notesUnavailable => 'Ноты пока не опубликованы';

  @override
  String get notesUnavailableBody =>
      'Для этого сборника редакция ещё не подготовила набор нот. Тексты и поиск работают офлайн.';

  @override
  String get notesDownloading => 'Скачиваем ноты…';

  @override
  String get notesChecksumError =>
      'Файл нот скачался с ошибкой. Проверьте интернет и попробуйте снова.';

  @override
  String get notesManageForSong => 'Ноты песни';

  @override
  String notesReady(int count) {
    return 'Ноты доступны: $count';
  }

  @override
  String notesDownloadError(String error) {
    return 'Не удалось скачать ноты: $error';
  }

  @override
  String get notesManage => 'Управление нотами';

  @override
  String get songOpenError => 'Не удалось открыть песню';

  @override
  String get songNotFound => 'Песня не найдена';

  @override
  String get songNotFoundSubtitle =>
      'Возможно, каталог обновился. Вернитесь к списку.';

  @override
  String get favoriteTooltip => 'Избранное';

  @override
  String get hideChords => 'Скрыть аккорды';

  @override
  String get showChords => 'Показать аккорды';

  @override
  String get openSheet => 'Открыть ноты';

  @override
  String get stageMode => 'Режим сцены';

  @override
  String get exitStageMode => 'Выйти из режима сцены';

  @override
  String get sharePdf => 'Поделиться PDF';

  @override
  String get shareText => 'Поделиться текстом';

  @override
  String get copyLink => 'Скопировать ссылку';

  @override
  String get linkCopied => 'Ссылка скопирована';

  @override
  String get biggerText => 'Крупнее текст';

  @override
  String get smallerText => 'Мельче текст';

  @override
  String get resetSize => 'Сбросить размер';

  @override
  String keyPicker(String key) {
    return 'Тональность: $key';
  }

  @override
  String tempoBpm(int tempo) {
    return '$tempo bpm';
  }

  @override
  String revertKey(String key) {
    return 'вернуть $key';
  }

  @override
  String get notesChip => 'Ноты';

  @override
  String get refrain => 'ПРИПЕВ';

  @override
  String notesSheetTitle(String title) {
    return 'Ноты · $title';
  }

  @override
  String get sheetOpenError => 'Не удалось открыть ноты';

  @override
  String pdfError(String error) {
    return 'Не удалось собрать PDF: $error';
  }

  @override
  String shareError(String error) {
    return 'Не удалось поделиться: $error';
  }

  @override
  String get songNotes => 'Заметки к песне';

  @override
  String get songNotesHint =>
      'Например: петь на 2-м куплете тише, вступление на гитаре…';

  @override
  String get songNotesSaved => 'Заметка сохранена';

  @override
  String get performed => 'Отметить исполнение';

  @override
  String get performanceSaved => 'Исполнение записано';

  @override
  String get performanceHistory => 'История исполнений';

  @override
  String get noPerformances => 'Пока нет записей об исполнении.';

  @override
  String performanceEntry(String date, String key, int tempo) {
    return '$date · $key · $tempo bpm';
  }

  @override
  String get keyOverride => 'Своя тональность';

  @override
  String get tempoOverride => 'Свой темп';

  @override
  String get resetOverrides => 'Сбросить настройки песни';

  @override
  String get autoscroll => 'Автопрокрутка';

  @override
  String get autoscrollStart => 'Включить автопрокрутку';

  @override
  String get autoscrollStop => 'Остановить автопрокрутку';

  @override
  String get autoscrollSpeed => 'Скорость прокрутки';

  @override
  String get stageKeepAwake => 'Не гасить экран';

  @override
  String get stageFullscreen => 'Полный экран';

  @override
  String get publishSetlist => 'Поделиться подборкой';

  @override
  String get setlistShared => 'Подборка отправлена в меню «Поделиться»';

  @override
  String audioUnavailable(String error) {
    return 'Аудио недоступно: $error';
  }

  @override
  String get listen => 'Слушать';

  @override
  String get pause => 'Пауза';

  @override
  String get audioSpeed => 'Скорость';

  @override
  String get submissionsTitle => 'Мои заявки';

  @override
  String get syncTooltip => 'Синхронизировать';

  @override
  String get propose => 'Предложить';

  @override
  String get serverNotConnectedBanner =>
      'Сервер не подключён: заявки сохраняются на устройстве и отправятся после подключения в разделе «Ещё».';

  @override
  String get configure => 'Настроить';

  @override
  String get submissionsReadError => 'Не удалось прочитать заявки';

  @override
  String get noSubmissionsTitle => 'Заявок пока нет';

  @override
  String get noSubmissionsSubtitle =>
      'Предложите песню или перевод — редактор проверит и опубликует материал в каталоге.';

  @override
  String get proposeSongCta => 'Предложить песню';

  @override
  String submissionSyncFailed(String error) {
    return 'Не удалось синхронизировать: $error';
  }

  @override
  String get syncing => 'Синхронизация…';

  @override
  String get typeSongText => 'Текст песни';

  @override
  String get typeTranslation => 'Перевод';

  @override
  String get typeSheet => 'Ноты';

  @override
  String get typeAudio => 'Аудио';

  @override
  String get statusApproved => 'Опубликовано';

  @override
  String get statusRejected => 'Отклонено';

  @override
  String get statusChanges => 'Нужны правки';

  @override
  String get statusPending => 'На проверке';

  @override
  String get statusQueued => 'В очереди';

  @override
  String editorComment(String comment) {
    return 'Комментарий редактора: $comment';
  }

  @override
  String get newSubmission => 'Новая заявка';

  @override
  String get submissionAuthorizedHint =>
      'Заявка уйдёт редактору после нажатия «Отправить».';

  @override
  String get submissionOfflineHint =>
      'Сервер не подключён: заявка сохранится на устройстве и отправится после подключения в разделе «Ещё».';

  @override
  String get songTitleLabel => 'Название песни';

  @override
  String get songTitleHint => 'Например: Великий Бог';

  @override
  String get songTitleRequired => 'Введите название';

  @override
  String get keyLabel => 'Тональность';

  @override
  String get tagsLabel => 'Темы';

  @override
  String get tagsHint => 'хвала, воскресение, молитва';

  @override
  String get tagsHelper => 'Через запятую — помогает поиску';

  @override
  String get lyricsLabel => 'Текст песни';

  @override
  String get lyricsHint => 'Куплеты отделяйте пустой строкой.';

  @override
  String get lyricsRequired => 'Введите текст песни';

  @override
  String get publishingNote =>
      'Публикуются только проверенные материалы. Указывайте автора и источник, если текст не ваш.';

  @override
  String get saving => 'Сохраняем…';

  @override
  String get send => 'Отправить';

  @override
  String get needStanza => 'Добавьте хотя бы один куплет.';

  @override
  String get submitted => 'Заявка отправлена на проверку.';

  @override
  String get savedOffline =>
      'Заявка сохранена. Отправится при следующей синхронизации.';

  @override
  String savedSyncFailed(String error) {
    return 'Заявка сохранена, но синхронизация не удалась: $error';
  }

  @override
  String saveFailed(String error) {
    return 'Не удалось сохранить заявку: $error';
  }

  @override
  String get updateNow => 'Обновить';

  @override
  String get notes => 'Ноты';

  @override
  String get settings => 'Настройки';

  @override
  String get syncNothing => 'Всё уже синхронизировано.';

  @override
  String syncResult(String parts) {
    return 'Синхронизировано: $parts.';
  }

  @override
  String syncFavoritesUp(int count) {
    return 'избранное ↑$count';
  }

  @override
  String syncFavoritesDown(int count) {
    return 'избранное ↓$count';
  }

  @override
  String syncSetlistsUp(int count) {
    return 'подборки ↑$count';
  }

  @override
  String syncSetlistsDown(int count) {
    return 'подборки ↓$count';
  }

  @override
  String syncSubmissionsUp(int count) {
    return 'заявки ↑$count';
  }

  @override
  String get serverNoToken => 'Сервер не вернул токен';

  @override
  String get authRequired => 'Требуется вход';

  @override
  String get preferencesSaved => 'Настройки песни сохранены';

  @override
  String get openNotes => 'Открыть ноты';

  @override
  String notesCount(int count) {
    return 'Ноты · $count';
  }

  @override
  String stageSpeed(String value) {
    return 'Скорость: $value';
  }

  @override
  String get performanceMark => 'Отметить исполнение';

  @override
  String get noteEditorTitle => 'Личная заметка';

  @override
  String get noteEditorHint => 'Слова, аккорды, комментарии…';

  @override
  String get shareSong => 'Поделиться текстом';

  @override
  String get saveSongSettings => 'Сохранить тональность и темп';

  @override
  String get chordsLabel => 'Аккорды';

  @override
  String get offlineVersion => 'офлайн-версия';
}
