import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/api/server_session.dart';
import '../core/db/app_database.dart';
import '../core/models/song.dart';
import '../core/repos/favorite_repository.dart';
import '../core/repos/setlist_repository.dart';
import '../core/repos/song_repository.dart';
import '../core/repos/submission_repository.dart';
import '../core/search/embedding_model.dart';
import '../core/sync/sync_service.dart';

export '../core/api/server_session.dart'
    show ServerSession, serverSessionProvider;

/// Overridden in `main()` with the opened database.
final databaseProvider =
    Provider<AppDatabase>((ref) => throw UnimplementedError());

final songRepositoryProvider = Provider<SongRepository>(
  (ref) => SongRepository(
    ref.watch(databaseProvider),
    queryEncoder: EmbeddingService.instance,
  ),
);

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => FavoriteRepository(ref.watch(databaseProvider)),
);

final setlistRepositoryProvider = Provider<SetlistRepository>(
  (ref) => SetlistRepository(ref.watch(databaseProvider)),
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
