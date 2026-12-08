import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/song.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';

class SetlistScreen extends ConsumerWidget {
  const SetlistScreen({super.key, required this.collectionId});

  final int collectionId;

  String _asText(String title, List<SetlistItem> items) {
    final buffer = StringBuffer('$title\n\n');
    for (final item in items) {
      final book = item.bookTitle == null ? '' : ' [${item.bookTitle}]';
      buffer.writeln('${item.position}. ${item.title}$book — ${item.key}');
    }
    return buffer.toString();
  }

  Future<void> _copy(
    BuildContext context,
    String title,
    List<SetlistItem> items,
  ) async {
    await Clipboard.setData(
      ClipboardData(text: _asText(title, items)),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.setlistCopied)),
      );
    }
  }

  Future<void> _share(
    BuildContext context,
    String title,
    List<SetlistItem> items,
  ) async {
    try {
      await Share.share(_asText(title, items), subject: title);
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.shareError('$error'))),
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    String title,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteSetlistTitle),
        content: Text(l10n.deleteSetlistBody(title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(setlistRepositoryProvider).delete(collectionId);
    ref.invalidate(setlistsProvider);
    ref.invalidate(setlistItemsProvider(collectionId));
    if (context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(setlistItemsProvider(collectionId));
    final l10n = context.l10n;
    final setlists =
        ref.watch(setlistsProvider).valueOrNull ?? const <SetlistSummary>[];
    final title = setlists
            .where((setlist) => setlist.id == collectionId)
            .map((setlist) => setlist.title)
            .firstOrNull ??
        l10n.setlistFallback;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          itemsAsync.maybeWhen(
            data: (items) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.copySetlist,
                  onPressed: items.isEmpty
                      ? null
                      : () => _copy(context, title, items),
                  icon: const Icon(Icons.copy_all_outlined),
                ),
                IconButton(
                  tooltip: l10n.publishSetlist,
                  onPressed: items.isEmpty
                      ? null
                      : () => _share(context, title, items),
                  icon: const Icon(Icons.ios_share),
                ),
              ],
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          IconButton(
            tooltip: l10n.deleteSetlistTitle,
            onPressed: () => _delete(context, ref, title),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.setlistReadError,
          subtitle: '$error',
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.playlist_add,
              title: l10n.setlistEmptyTitle,
              subtitle: l10n.setlistEmptySubtitle,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 32),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(indent: 76),
            itemBuilder: (context, index) {
              final item = items[index];
              return Dismissible(
                key: ValueKey(item.songNumber),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Icon(Icons.delete_outline,
                      color: Theme.of(context).colorScheme.onErrorContainer),
                ),
                onDismissed: (_) async {
                  await ref
                      .read(setlistRepositoryProvider)
                      .removeSong(collectionId, item.songNumber);
                  ref.invalidate(setlistItemsProvider(collectionId));
                  ref.invalidate(setlistsProvider);
                },
                child: ListTile(
                  leading: ExcludeSemantics(
                    child: Text(
                      '${item.position}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  title: Text(item.title),
                  subtitle: Text(
                    item.bookTitle == null
                        ? item.key
                        : '${item.bookTitle} · ${item.key}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/song/${item.songNumber}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
