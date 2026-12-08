import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/song_tile.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoritesProvider);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.favoritesTitle)),
      body: favoritesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.favoritesReadError,
          subtitle: '$error',
        ),
        data: (songs) {
          if (songs.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_border,
              title: l10n.favoritesEmptyTitle,
              subtitle: l10n.favoritesEmptySubtitle,
              action: FilledButton.icon(
                onPressed: () => context.go('/library'),
                icon: const Icon(Icons.library_music),
                label: Text(l10n.openBooks),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(favoritesProvider);
              try {
                await ref.read(favoritesProvider.future);
              } on Object {
                // The provider exposes the error to the screen; keep the
                // refresh indicator from surfacing an unhandled exception.
              }
            },
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: songs.length,
              separatorBuilder: (_, __) => const Divider(indent: 76),
              itemBuilder: (context, index) =>
                  SongTile(song: songs[index], showBook: true),
            ),
          );
        },
      ),
    );
  }
}
