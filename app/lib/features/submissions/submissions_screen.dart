import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/repos/submission_repository.dart';
import '../../widgets/empty_state.dart';

class SubmissionsScreen extends ConsumerWidget {
  const SubmissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(submissionsProvider);
    final syncState = ref.watch(syncControllerProvider);
    final session = ref.watch(serverSessionProvider);
    final theme = Theme.of(context);

    Future<void> runSync() async {
      await ref.read(syncControllerProvider.notifier).sync();
      if (!context.mounted) return;
      final outcome = ref.read(syncControllerProvider);
      final message = outcome.when(
        data: (summary) => summary?.message ?? 'Готово.',
        error: (error, _) => 'Не удалось синхронизировать: $error',
        loading: () => 'Синхронизация…',
      );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заявки'),
        actions: [
          IconButton(
            tooltip: 'Синхронизировать',
            onPressed: syncState.isLoading ? null : runSync,
            icon: syncState.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_sync),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/submissions/new'),
        icon: const Icon(Icons.add),
        label: const Text('Предложить'),
      ),
      body: Column(
        children: [
          if (!session.isAuthorized)
            MaterialBanner(
              content: const Text(
                'Сервер не подключён: заявки сохраняются на устройстве и отправятся '
                'после подключения в разделе «Ещё».',
              ),
              leading: const Icon(Icons.cloud_off),
              actions: [
                TextButton(
                  onPressed: () => context.go('/settings'),
                  child: const Text('Настроить'),
                ),
              ],
            ),
          Expanded(
            child: submissionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: 'Не удалось прочитать заявки',
                subtitle: '$error',
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.outbox_outlined,
                    title: 'Заявок пока нет',
                    subtitle: 'Предложите песню или перевод — редактор проверит '
                        'и опубликует материал в каталоге.',
                    action: FilledButton.icon(
                      onPressed: () => context.push('/submissions/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Предложить песню'),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: runSync,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _SubmissionCard(item: item, theme: theme);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.item, required this.theme});

  final SubmissionRecord item;
  final ThemeData theme;

  static const Map<String, String> _typeLabels = {
    'song_text': 'Текст песни',
    'translation': 'Перевод',
    'sheet': 'Ноты',
    'audio': 'Аудио',
  };

  ({String label, Color color}) _status() {
    switch (item.status) {
      case 'approved':
        return (label: 'Опубликовано', color: Colors.green);
      case 'rejected':
        return (label: 'Отклонено', color: theme.colorScheme.error);
      case 'changes_requested':
        return (label: 'Нужны правки', color: Colors.orange);
      case 'pending':
        return (label: 'На проверке', color: Colors.blue);
      default:
        return (label: 'В очереди', color: theme.colorScheme.outline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status();
    final title = item.payload['title'];
    final date = DateTime.fromMillisecondsSinceEpoch(item.createdAt);
    final formatted =
        '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title is String && title.trim().isNotEmpty
                        ? title
                        : _typeLabels[item.type] ?? item.type,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: status.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.label,
                    style: theme.textTheme.labelSmall?.copyWith(color: status.color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${_typeLabels[item.type] ?? item.type} · $formatted',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (item.comment != null && item.comment!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Комментарий редактора: ${item.comment}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
