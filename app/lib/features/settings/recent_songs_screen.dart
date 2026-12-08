import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/song_tile.dart';

class RecentSongsScreen extends ConsumerWidget {
  const RecentSongsScreen({super.key});

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clearRecent),
        content: Text(l10n.clearRecentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.clearRecent),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(activityRepositoryProvider).clearRecent();
    ref.invalidate(recentSongsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.clearRecentDone)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentAsync = ref.watch(recentSongsProvider);
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recentTitle),
        actions: [
          recentAsync.maybeWhen(
            data: (songs) => songs.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: l10n.clearRecent,
                    onPressed: () => _clear(context, ref),
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: recentAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.recentlyOpened,
          subtitle: '$error',
        ),
        data: (songs) {
          if (songs.isEmpty) {
            return EmptyState(
              icon: Icons.history,
              title: l10n.recentTitle,
              subtitle: l10n.recentEmpty,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 32),
            itemCount: songs.length,
            separatorBuilder: (_, __) => const Divider(indent: 76),
            itemBuilder: (context, index) =>
                SongTile(song: songs[index], showBook: true),
          );
        },
      ),
    );
  }
}
