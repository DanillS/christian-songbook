import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/db/app_database.dart';
import '../core/models/song.dart';
import '../core/repos/favorite_repository.dart';
import '../core/repos/setlist_repository.dart';
import '../core/repos/song_repository.dart';

/// Overridden in `main()` with the opened database.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());

final songRepositoryProvider = Provider<SongRepository>(
  (ref) => SongRepository(ref.watch(databaseProvider)),
);

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => FavoriteRepository(ref.watch(databaseProvider)),
);

final setlistRepositoryProvider = Provider<SetlistRepository>(
  (ref) => SetlistRepository(ref.watch(databaseProvider)),
);

final allSongsProvider = FutureProvider<List<SongSummary>>(
  (ref) => ref.watch(songRepositoryProvider).all(),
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
  (ref, collectionId) => ref.watch(setlistRepositoryProvider).items(collectionId),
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
