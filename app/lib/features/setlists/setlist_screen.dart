import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/song.dart';
import '../../core/providers.dart';
import '../../widgets/empty_state.dart';

class SetlistScreen extends ConsumerWidget {
  const SetlistScreen({super.key, required this.collectionId});

  final int collectionId;

  Future<void> _export(BuildContext context, WidgetRef ref, String title,
      List<SetlistItem> items) async {
    final buffer = StringBuffer('$title\n\n');
    for (final item in items) {
      final book = item.bookTitle == null ? '' : ' [${item.bookTitle}]';
      buffer.writeln('${item.position}. ${item.title}$book — ${item.key}');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Список скопирован в буфер обмена')),
      );
    }
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить подборку?'),
        content: Text(
            '«$title» будет удалена с устройства. Песни останутся в каталоге.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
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
    final setlists =
        ref.watch(setlistsProvider).valueOrNull ?? const <SetlistSummary>[];
    final title = setlists
            .where((setlist) => setlist.id == collectionId)
            .map((setlist) => setlist.title)
            .firstOrNull ??
        'Подборка';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          itemsAsync.maybeWhen(
            data: (items) => IconButton(
              tooltip: 'Скопировать список',
              onPressed: items.isEmpty
                  ? null
                  : () => _export(context, ref, title, items),
              icon: const Icon(Icons.ios_share),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          IconButton(
            tooltip: 'Удалить подборку',
            onPressed: () => _delete(context, ref, title),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Ошибка чтения подборки',
          subtitle: '$error',
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.playlist_add,
              title: 'В подборке пусто',
              subtitle: 'Откройте песню и нажмите «Добавить в подборку».',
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
