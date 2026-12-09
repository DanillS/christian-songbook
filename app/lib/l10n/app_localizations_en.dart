// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Christian Songbooks';

  @override
  String get navBooks => 'Books';

  @override
  String get navSearch => 'Search';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navSetlists => 'Setlists';

  @override
  String get navMore => 'More';

  @override
  String get fabSuggest => 'Find';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get create => 'Create';

  @override
  String get delete => 'Delete';

  @override
  String get retry => 'Retry';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get all => 'All';

  @override
  String get system => 'System';

  @override
  String get booksTitle => 'Songbooks';

  @override
  String get searchHint => 'Title, line, number or meaning…';

  @override
  String get booksOpenError => 'Could not open the songbooks';

  @override
  String get booksEmptyTitle => 'No songbooks found';

  @override
  String get booksEmptySubtitle => 'Update or reinstall the app.';

  @override
  String get booksIntro => 'Choose a songbook — lyrics are available offline.';

  @override
  String songsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs',
    );
    return '$_temp0';
  }

  @override
  String get languageRu => 'Russian';

  @override
  String get languageUk => 'Ukrainian';

  @override
  String get languageRo => 'Romanian';

  @override
  String get languageOs => 'Ossetian';

  @override
  String get recentlyOpened => 'Recently opened';

  @override
  String get recentEmpty => 'Songs you open will appear here.';

  @override
  String get recentTitle => 'Recently opened';

  @override
  String get clearRecent => 'Clear history';

  @override
  String get clearRecentBody => 'Remove the list of recently opened songs?';

  @override
  String get clearRecentDone => 'History cleared';

  @override
  String get clearRecentEmpty => 'History is already empty';

  @override
  String get collectionFallback => 'Songbook';

  @override
  String bookSubtitle(String prefix, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$prefix · $_temp0';
  }

  @override
  String get libraryOpenError => 'Could not open the songbook';

  @override
  String get libraryEmptyTitle => 'No songs found';

  @override
  String get libraryEmptySubtitle =>
      'Clear the topic filter or add songs to the catalogue.';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchSemanticHint =>
      'What is the song about? For example: hope in a difficult hour';

  @override
  String get searchByMeaning => 'By meaning';

  @override
  String searchStats(int count, String ms) {
    return '$count · $ms ms';
  }

  @override
  String get searchEngineOnnx => 'Semantic search (rubert-tiny2)';

  @override
  String get searchEngineTfidf => 'Hybrid: words + TF-IDF';

  @override
  String get searchEngineLexical => 'Word search';

  @override
  String get searchFailed => 'Search failed';

  @override
  String get searchEmptyTitle => 'Search by words or meaning';

  @override
  String get searchEmptySubtitle =>
      '“forgiveness”, “Easter”, “peace in my heart”, hope, grace, 希望, or a song number.\nSearch works fully offline.';

  @override
  String get searchNoResults => 'Nothing found';

  @override
  String get searchNoResultsSubtitle =>
      'Try different words or turn off semantic search.';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesReadError => 'Could not read favorites';

  @override
  String get favoritesEmptyTitle => 'Nothing here yet';

  @override
  String get favoritesEmptySubtitle =>
      'Mark songs with a star — they will appear here and stay available offline.';

  @override
  String get openBooks => 'Open songbooks';

  @override
  String get setlistsTitle => 'My setlists';

  @override
  String get setlistsReadError => 'Could not read setlists';

  @override
  String get setlistsEmptyTitle => 'No setlists yet';

  @override
  String get setlistsEmptySubtitle =>
      'Build a song order for a service: add songs from a song page or create a setlist here.';

  @override
  String get createSetlist => 'Create setlist';

  @override
  String get newSetlist => 'New setlist';

  @override
  String get setlistNameHint => 'For example: Easter service';

  @override
  String get setlistNameHintShort => 'For example: Sunday service';

  @override
  String get copySetlist => 'Copy list';

  @override
  String get setlistCopied => 'List copied to the clipboard';

  @override
  String get deleteSetlistTitle => 'Delete this setlist?';

  @override
  String deleteSetlistBody(String title) {
    return '“$title” will be removed from the device. The songs stay in the catalogue.';
  }

  @override
  String get setlistReadError => 'Could not read the setlist';

  @override
  String get setlistEmptyTitle => 'This setlist is empty';

  @override
  String get setlistEmptySubtitle => 'Open a song and tap “Add to setlist”.';

  @override
  String get setlistFallback => 'Setlist';

  @override
  String setlistAddTitle(String title) {
    return 'Add “$title”';
  }

  @override
  String get alreadyInSetlist => 'This song is already in the setlist';

  @override
  String get addToSetlist => 'Add to setlist';

  @override
  String setlistSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs',
    );
    return '$_temp0';
  }

  @override
  String get moreTitle => 'More';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageSection => 'Language';

  @override
  String get languageSystem => 'Use system setting';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageChinese => '中文';

  @override
  String get languageHint =>
      'Interface, songbook titles and lyrics. Changing the language also switches the song texts.';

  @override
  String get serverSection => 'Server';

  @override
  String get serverDescription =>
      'The app works offline. The server is only needed to sync favorites and setlists and to send submissions to an editor.';

  @override
  String get apiAddress => 'API address';

  @override
  String connectedAs(String id) {
    return 'Connected · $id';
  }

  @override
  String get notConnected => 'Not connected';

  @override
  String lastSync(String value) {
    return 'sync: $value';
  }

  @override
  String get connect => 'Connect';

  @override
  String get sync => 'Sync';

  @override
  String get serverConnected => 'Server connected.';

  @override
  String get syncDone => 'Done.';

  @override
  String get serverUrlRequired => 'Enter the server address';

  @override
  String get serverUrlFirst => 'Enter the server address first';

  @override
  String connectFailed(String error) {
    return 'Could not connect: $error';
  }

  @override
  String syncFailed(String error) {
    return 'Sync error: $error';
  }

  @override
  String get mySubmissions => 'My submissions';

  @override
  String get noActiveSubmissions => 'No active submissions';

  @override
  String queuedSubmissions(int count) {
    return 'Queued: $count';
  }

  @override
  String get localQueue => 'Local queue';

  @override
  String get proposeSong => 'Suggest a song';

  @override
  String get proposeSubtitle =>
      'Lyrics or a translation — an editor will review it';

  @override
  String get contentSection => 'Content';

  @override
  String get statBooks => 'Songbooks';

  @override
  String get statSongs => 'Songs';

  @override
  String get statStanzas => 'Stanzas';

  @override
  String get statTags => 'Topics';

  @override
  String get statFavorites => 'Favorites';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutBody =>
      'The app works without the internet: lyrics, search, favorites and setlists are stored on the device. Semantic search runs locally (ONNX rubert-tiny2, with a TF-IDF fallback) and sends no data to the network.';

  @override
  String get versionLabel => 'Version';

  @override
  String get schemaLabel => 'Data schema';

  @override
  String get formatLabel => 'Format';

  @override
  String get formatValue => 'content packs + local DB';

  @override
  String get updatesSection => 'Updates';

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get checkingUpdates => 'Checking…';

  @override
  String get upToDate => 'You have the latest version';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String updateAvailableBody(String version) {
    return 'Version $version may include new songs, sheet music and fixes.';
  }

  @override
  String get openRelease => 'Open the release page';

  @override
  String updateCheckFailed(String error) {
    return 'Could not check for updates: $error';
  }

  @override
  String updateBanner(String version) {
    return 'Update $version is available';
  }

  @override
  String get later => 'Later';

  @override
  String get view => 'View';

  @override
  String get notesSection => 'Sheet music';

  @override
  String notesBundled(int count) {
    return 'Bundled sheet music: $count songs';
  }

  @override
  String get notesPacksHint =>
      'Sheet music can be downloaded as separate packs to keep the app small.';

  @override
  String notesForBook(String book) {
    return 'Sheet music for “$book”';
  }

  @override
  String get downloadNotes => 'Download songbook sheet music';

  @override
  String get notesUnavailable => 'Sheet music is not published yet';

  @override
  String get notesUnavailableBody =>
      'The editors have not prepared a sheet-music pack for this songbook yet. Lyrics and search work offline.';

  @override
  String get notesDownloading => 'Downloading sheet music…';

  @override
  String notesReady(int count) {
    return 'Sheet music available: $count';
  }

  @override
  String notesDownloadError(String error) {
    return 'Could not download sheet music: $error';
  }

  @override
  String get notesManage => 'Manage sheet music';

  @override
  String get songOpenError => 'Could not open the song';

  @override
  String get songNotFound => 'Song not found';

  @override
  String get songNotFoundSubtitle =>
      'The catalogue may have been updated. Go back to the list.';

  @override
  String get favoriteTooltip => 'Favorite';

  @override
  String get hideChords => 'Hide chords';

  @override
  String get showChords => 'Show chords';

  @override
  String get openSheet => 'Open sheet music';

  @override
  String get stageMode => 'Stage mode';

  @override
  String get exitStageMode => 'Exit stage mode';

  @override
  String get sharePdf => 'Share PDF';

  @override
  String get shareText => 'Share lyrics';

  @override
  String get copyLink => 'Copy link';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get biggerText => 'Larger text';

  @override
  String get smallerText => 'Smaller text';

  @override
  String get resetSize => 'Reset text size';

  @override
  String keyPicker(String key) {
    return 'Key: $key';
  }

  @override
  String tempoBpm(int tempo) {
    return '$tempo bpm';
  }

  @override
  String revertKey(String key) {
    return 'back to $key';
  }

  @override
  String get notesChip => 'Sheet music';

  @override
  String get refrain => 'CHORUS';

  @override
  String notesSheetTitle(String title) {
    return 'Sheet music · $title';
  }

  @override
  String get sheetOpenError => 'Could not open the sheet music';

  @override
  String pdfError(String error) {
    return 'Could not build the PDF: $error';
  }

  @override
  String shareError(String error) {
    return 'Could not share: $error';
  }

  @override
  String get songNotes => 'Song notes';

  @override
  String get songNotesHint =>
      'For example: sing the second verse softly, guitar intro…';

  @override
  String get songNotesSaved => 'Note saved';

  @override
  String get performed => 'Mark as performed';

  @override
  String get performanceSaved => 'Performance recorded';

  @override
  String get performanceHistory => 'Performance history';

  @override
  String get noPerformances => 'No performances recorded yet.';

  @override
  String performanceEntry(String date, String key, int tempo) {
    return '$date · $key · $tempo bpm';
  }

  @override
  String get keyOverride => 'Custom key';

  @override
  String get tempoOverride => 'Custom tempo';

  @override
  String get resetOverrides => 'Reset song settings';

  @override
  String get autoscroll => 'Autoscroll';

  @override
  String get autoscrollStart => 'Start autoscroll';

  @override
  String get autoscrollStop => 'Stop autoscroll';

  @override
  String get autoscrollSpeed => 'Autoscroll speed';

  @override
  String get stageKeepAwake => 'Keep the screen on';

  @override
  String get stageFullscreen => 'Full screen';

  @override
  String get publishSetlist => 'Share setlist';

  @override
  String get setlistShared => 'Setlist opened in the share menu';

  @override
  String audioUnavailable(String error) {
    return 'Audio unavailable: $error';
  }

  @override
  String get listen => 'Listen';

  @override
  String get pause => 'Pause';

  @override
  String get audioSpeed => 'Speed';

  @override
  String get submissionsTitle => 'My submissions';

  @override
  String get syncTooltip => 'Sync';

  @override
  String get propose => 'Suggest';

  @override
  String get serverNotConnectedBanner =>
      'The server is not connected: submissions are stored on the device and will be sent after you connect in “More”.';

  @override
  String get configure => 'Set up';

  @override
  String get submissionsReadError => 'Could not read submissions';

  @override
  String get noSubmissionsTitle => 'No submissions yet';

  @override
  String get noSubmissionsSubtitle =>
      'Suggest a song or a translation — an editor will review and publish it in the catalogue.';

  @override
  String get proposeSongCta => 'Suggest a song';

  @override
  String submissionSyncFailed(String error) {
    return 'Could not sync: $error';
  }

  @override
  String get syncing => 'Syncing…';

  @override
  String get typeSongText => 'Song lyrics';

  @override
  String get typeTranslation => 'Translation';

  @override
  String get typeSheet => 'Sheet music';

  @override
  String get typeAudio => 'Audio';

  @override
  String get statusApproved => 'Published';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusChanges => 'Changes requested';

  @override
  String get statusPending => 'Under review';

  @override
  String get statusQueued => 'Queued';

  @override
  String editorComment(String comment) {
    return 'Editor\'s comment: $comment';
  }

  @override
  String get newSubmission => 'New submission';

  @override
  String get submissionAuthorizedHint =>
      'The submission will be sent to an editor after you tap “Send”.';

  @override
  String get submissionOfflineHint =>
      'The server is not connected: the submission is stored on the device and will be sent after you connect in “More”.';

  @override
  String get songTitleLabel => 'Song title';

  @override
  String get songTitleHint => 'For example: How Great Thou Art';

  @override
  String get songTitleRequired => 'Enter a title';

  @override
  String get keyLabel => 'Key';

  @override
  String get tagsLabel => 'Topics';

  @override
  String get tagsHint => 'praise, resurrection, prayer';

  @override
  String get tagsHelper => 'Comma-separated — helps search';

  @override
  String get lyricsLabel => 'Song lyrics';

  @override
  String get lyricsHint => 'Separate verses with an empty line.';

  @override
  String get lyricsRequired => 'Enter the song lyrics';

  @override
  String get publishingNote =>
      'Only reviewed material is published. Credit the author and source if the lyrics are not yours.';

  @override
  String get saving => 'Saving…';

  @override
  String get send => 'Send';

  @override
  String get needStanza => 'Add at least one verse.';

  @override
  String get submitted => 'Submission sent for review.';

  @override
  String get savedOffline =>
      'Submission saved. It will be sent on the next sync.';

  @override
  String savedSyncFailed(String error) {
    return 'Submission saved, but sync failed: $error';
  }

  @override
  String saveFailed(String error) {
    return 'Could not save the submission: $error';
  }

  @override
  String get updateNow => 'Update';

  @override
  String get notes => 'Sheet music';

  @override
  String get settings => 'Settings';

  @override
  String get syncNothing => 'Everything is already synced.';

  @override
  String syncResult(String parts) {
    return 'Synced: $parts.';
  }

  @override
  String syncFavoritesUp(int count) {
    return 'favorites ↑$count';
  }

  @override
  String syncFavoritesDown(int count) {
    return 'favorites ↓$count';
  }

  @override
  String syncSetlistsUp(int count) {
    return 'setlists ↑$count';
  }

  @override
  String syncSetlistsDown(int count) {
    return 'setlists ↓$count';
  }

  @override
  String syncSubmissionsUp(int count) {
    return 'submissions ↑$count';
  }

  @override
  String get serverNoToken => 'The server did not return a token';

  @override
  String get authRequired => 'Sign-in required';

  @override
  String get preferencesSaved => 'Song settings saved';

  @override
  String get openNotes => 'Open sheet music';

  @override
  String notesCount(int count) {
    return 'Sheet music · $count';
  }

  @override
  String stageSpeed(String value) {
    return 'Speed: $value';
  }

  @override
  String get performanceMark => 'Log a performance';

  @override
  String get noteEditorTitle => 'Personal note';

  @override
  String get noteEditorHint => 'Lyrics, chords, comments…';

  @override
  String get shareSong => 'Share lyrics';

  @override
  String get saveSongSettings => 'Save key and tempo';

  @override
  String get chordsLabel => 'Chords';

  @override
  String get offlineVersion => 'offline edition';

  @override
  String get machineTranslation => 'machine translation';
}
