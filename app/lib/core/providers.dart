import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/api/server_session.dart';
import '../core/db/app_database.dart';
import '../core/models/song.dart';
import '../core/repos/favorite_repository.dart';
import '../core/repos/activity_repository.dart';
import '../core/repos/setlist_repository.dart';
import '../core/repos/song_repository.dart';
import '../core/repos/submission_repository.dart';
import '../core/search/embedding_model.dart';
import '../core/services/note_pack_service.dart';
import '../core/services/update_service.dart';
import '../core/sync/sync_service.dart';

export '../core/api/server_session.dart'
    show ServerSession, serverSessionProvider;

/// Overridden in `main()` with the opened database.
final databaseProvider =
    Provider<AppDatabase>((ref) => throw UnimplementedError());

/// Language used for translated song titles and lyrics (ru/en/zh).
/// Changing the interface language rebuilds every repository so lists and the
/// open song screen switch language immediately.
final contentLocaleProvider = Provider<String>((ref) {
  final selected = ref.watch(localeControllerProvider)?.languageCode;
  final code = selected ??
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  return switch (code) {
    'en' => 'en',
    'zh' => 'zh',
    _ => 'ru',
  };
});

final songRepositoryProvider = Provider<SongRepository>(
  (ref) => SongRepository(
    ref.watch(databaseProvider),
    locale: ref.watch(contentLocaleProvider),
    queryEncoder: EmbeddingService.instance,
  ),
);

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => FavoriteRepository(
    ref.watch(databaseProvider),
    locale: ref.watch(contentLocaleProvider),
  ),
);

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(
    ref.watch(databaseProvider),
    locale: ref.watch(contentLocaleProvider),
  ),
);

final notePackServiceProvider = Provider<NotePackService>(
  (ref) => NotePackService(ref.watch(databaseProvider)),
);

final updateServiceProvider = Provider<UpdateService>(
  (ref) => UpdateService(),
);

final appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

final setlistRepositoryProvider = Provider<SetlistRepository>(
  (ref) => SetlistRepository(
    ref.watch(databaseProvider),
    locale: ref.watch(contentLocaleProvider),
  ),
);

final submissionRepositoryProvider = Provider<SubmissionRepository>(
  (ref) => SubmissionRepository(ref.watch(databaseProvider)),
);

final submissionsProvider = FutureProvider<List<SubmissionRecord>>(
  (ref) => ref.watch(submissionRepositoryProvider).list(),
);

final pendingSubmissionsProvider = FutureProvider<int>(
  (ref) => ref.watch(submissionRepositoryProvider).pendingCount(),
);

final allSongsProvider = FutureProvider<List<SongSummary>>(
  (ref) => ref.watch(songRepositoryProvider).all(),
);

final booksProvider = FutureProvider<List<BookSummary>>(
  (ref) => ref.watch(songRepositoryProvider).books(),
);

final bookSongsProvider = FutureProvider.family<List<SongSummary>, int>(
  (ref, bookId) => ref.watch(songRepositoryProvider).all(bookId: bookId),
);

final bookTagsProvider = FutureProvider.family<List<String>, int>(
  (ref, bookId) => ref.watch(songRepositoryProvider).tags(bookId: bookId),
);

final tagsProvider = FutureProvider<List<String>>(
  (ref) => ref.watch(songRepositoryProvider).tags(),
);

final favoritesProvider = FutureProvider<List<SongSummary>>(
  (ref) => ref.watch(favoriteRepositoryProvider).list(),
);

final songDetailProvider = FutureProvider.family<SongDetail?, int>(
  (ref, number) => ref.watch(songRepositoryProvider).detail(number),
);

final statsProvider = FutureProvider<Map<String, int>>(
  (ref) => ref.watch(songRepositoryProvider).stats(),
);

final recentSongsProvider = FutureProvider<List<SongSummary>>(
  (ref) => ref.watch(activityRepositoryProvider).recent(),
);

final songNoteProvider = FutureProvider.family<String?, int>(
  (ref, number) => ref.watch(activityRepositoryProvider).note(number),
);

final songOverrideProvider = FutureProvider.family<SongOverride?, int>(
  (ref, number) => ref.watch(activityRepositoryProvider).override(number),
);

final performancesProvider = FutureProvider.family<List<PerformanceRecord>, int>(
  (ref, number) => ref.watch(activityRepositoryProvider).performances(number),
);

/// Notes installed by a downloaded pack, keyed as `PREFIX|IDX`.
final downloadedNotesProvider =
    FutureProvider.family<List<SheetNote>, String>((ref, key) async {
  final separator = key.indexOf('|');
  if (separator <= 0) return const [];
  final prefix = key.substring(0, separator);
  final idx = key.substring(separator + 1);
  return ref.watch(notePackServiceProvider).notesFor(prefix, idx);
});

/// Availability of the downloadable pack for a collection prefix.
final notePackInfoProvider =
    FutureProvider.family<NotePackInfo?, String>((ref, prefix) {
  return ref.watch(notePackServiceProvider).info(prefix);
});

final setlistsProvider = FutureProvider<List<SetlistSummary>>(
  (ref) => ref.watch(setlistRepositoryProvider).all(),
);

final setlistItemsProvider = FutureProvider.family<List<SetlistItem>, int>(
  (ref, collectionId) =>
      ref.watch(setlistRepositoryProvider).items(collectionId),
);

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController() : super(ThemeMode.system) {
    _load();
  }

  static const _key = 'theme_mode';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_key);
    if (stored == null) return;
    state = ThemeMode.values.firstWhere(
      (mode) => mode.name == stored,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>(
  (ref) => ThemeModeController(),
);

/// Persisted interface locale.  `null` means "follow the system locale".
class LocaleController extends StateNotifier<Locale?> {
  LocaleController() : super(null) {
    _load();
  }

  static const String _key = 'app_locale';
  static const List<Locale> supported = [
    Locale('ru'),
    Locale('en'),
    Locale('zh'),
  ];

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_key);
    if (stored == null || stored == 'system') return;
    state = Locale(stored);
  }

  Future<void> setCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    if (code == 'system') {
      state = null;
      await prefs.setString(_key, 'system');
      return;
    }
    state = Locale(code);
    await prefs.setString(_key, code);
  }
}

final localeControllerProvider =
    StateNotifierProvider<LocaleController, Locale?>(
  (ref) => LocaleController(),
);

class UpdateController extends StateNotifier<AsyncValue<UpdateCheck?>> {
  UpdateController(this._service) : super(const AsyncData(null)) {
    Future<void>.microtask(() => check(showLoading: false));
  }

  final UpdateService _service;

  Future<void> check({bool force = false, bool showLoading = true}) async {
    if (showLoading) state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _service.check(force: force),
    );
  }

  Future<bool> isDismissed(String version) => _service.isDismissed(version);

  Future<void> dismiss(String version) => _service.dismiss(version);
}

final updateControllerProvider =
    StateNotifierProvider<UpdateController, AsyncValue<UpdateCheck?>>(
  (ref) => UpdateController(ref.watch(updateServiceProvider)),
);

/// Version whose update banner the user has already hidden.
final dismissedUpdateVersionProvider = FutureProvider<String?>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('dismissed_update_version');
});

/// Runs connect/sync against the optional server and exposes progress.
class SyncController extends StateNotifier<AsyncValue<SyncSummary?>> {
  SyncController({
    required this.database,
    required this.session,
    required this.onDataChanged,
  }) : super(const AsyncData(null));

  final AppDatabase database;
  final ServerSessionController session;
  final VoidCallback onDataChanged;

  Future<void> connect(String baseUrl) async {
    final normalized = baseUrl.trim();
    if (normalized.isEmpty) {
      state = AsyncError('Укажите адрес сервера', StackTrace.current);
      return;
    }

    final client = ApiClient(baseUrl: normalized);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        await client.signInAnonymously(session.state.deviceId);
        await session.update(
          baseUrl: normalized,
          token: client.token,
          userId: client.userId,
        );
        final summary = await SyncService(
          database,
          client,
          deviceId: session.state.deviceId,
        ).run();
        await session.update(token: client.token, userId: client.userId);
        return summary;
      } finally {
        client.close();
      }
    });
    _notifyIfDone();
  }

  Future<void> sync() async {
    final current = session.state;
    if (current.baseUrl.trim().isEmpty) {
      state = AsyncError('Сначала укажите адрес сервера', StackTrace.current);
      return;
    }

    final client = ApiClient(baseUrl: current.baseUrl)
      ..token = current.token
      ..userId = current.userId;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        if (client.token == null) {
          await client.signInAnonymously(current.deviceId);
        }
        final summary = await SyncService(
          database,
          client,
          deviceId: current.deviceId,
        ).run();
        await session.update(token: client.token, userId: client.userId);
        return summary;
      } finally {
        client.close();
      }
    });
    _notifyIfDone();
  }

  void _notifyIfDone() {
    if (state.hasValue) onDataChanged();
  }
}

final syncControllerProvider =
    StateNotifierProvider<SyncController, AsyncValue<SyncSummary?>>((ref) {
  return SyncController(
    database: ref.watch(databaseProvider),
    session: ref.watch(serverSessionProvider.notifier),
    onDataChanged: () {
      ref.invalidate(favoritesProvider);
      ref.invalidate(setlistsProvider);
      ref.invalidate(setlistItemsProvider);
      ref.invalidate(submissionsProvider);
      ref.invalidate(pendingSubmissionsProvider);
      ref.invalidate(allSongsProvider);
      ref.invalidate(bookSongsProvider);
      ref.invalidate(songDetailProvider);
      ref.invalidate(tagsProvider);
      ref.invalidate(statsProvider);
    },
  );
});
