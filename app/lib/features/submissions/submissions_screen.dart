import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/sync_messages.dart';
import '../../core/providers.dart';
import '../../core/repos/submission_repository.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';

class SubmissionsScreen extends ConsumerWidget {
  const SubmissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(submissionsProvider);
    final syncState = ref.watch(syncControllerProvider);
    final session = ref.watch(serverSessionProvider);
    final theme = Theme.of(context);
    final l10n = context.l10n;

    Future<void> runSync() async {
      await ref.read(syncControllerProvider.notifier).sync();
      if (!context.mounted) return;
      final outcome = ref.read(syncControllerProvider);
      final message = outcome.when(
        data: (summary) => summary == null
            ? l10n.syncDone
            : localizeSyncSummary(l10n, summary),
        error: (error, _) =>
            l10n.submissionSyncFailed(localizeApiError(l10n, error)),
        loading: () => l10n.syncing,
      );
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.submissionsTitle),
        actions: [
          IconButton(
            tooltip: l10n.syncTooltip,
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
        label: Text(l10n.propose),
      ),
      body: Column(
        children: [
          if (!session.isAuthorized)
            MaterialBanner(
              content: Text(l10n.serverNotConnectedBanner),
              leading: const Icon(Icons.cloud_off),
              actions: [
                TextButton(
                  onPressed: () => context.go('/settings'),
                  child: Text(l10n.configure),
                ),
              ],
            ),
          Expanded(
            child: submissionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: l10n.submissionsReadError,
                subtitle: '$error',
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.outbox_outlined,
                    title: l10n.noSubmissionsTitle,
                    subtitle: l10n.noSubmissionsSubtitle,
                    action: FilledButton.icon(
                      onPressed: () => context.push('/submissions/new'),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.proposeSongCta),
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

  String _typeLabel(AppLocalizations l10n) {
    return switch (item.type) {
      'song_text' => l10n.typeSongText,
      'translation' => l10n.typeTranslation,
      'sheet' => l10n.typeSheet,
      'audio' => l10n.typeAudio,
      _ => item.type,
    };
  }

  ({String label, Color color}) _status(AppLocalizations l10n) {
    switch (item.status) {
      case 'approved':
        return (label: l10n.statusApproved, color: Colors.green);
      case 'rejected':
        return (label: l10n.statusRejected, color: theme.colorScheme.error);
      case 'changes_requested':
        return (label: l10n.statusChanges, color: Colors.orange);
      case 'pending':
        return (label: l10n.statusPending, color: Colors.blue);
      default:
        return (label: l10n.statusQueued, color: theme.colorScheme.outline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = _status(l10n);
    final title = item.payload['title'];
    final date = DateTime.fromMillisecondsSinceEpoch(item.createdAt);
    final formatted = '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';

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
                        : _typeLabel(l10n),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: status.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.label,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: status.color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${_typeLabel(l10n)} · $formatted',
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
                  l10n.editorComment(item.comment!),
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
