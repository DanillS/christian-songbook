import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';

class SetlistsScreen extends ConsumerWidget {
  const SetlistsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.newSetlist),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.setlistNameHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.create),
          ),
        ],
      ),
    );

    if (name == null || name.trim().isEmpty) return;
    final id = await ref.read(setlistRepositoryProvider).create(name.trim());
    ref.invalidate(setlistsProvider);
    if (context.mounted) context.push('/setlists/$id');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setlistsAsync = ref.watch(setlistsProvider);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.setlistsTitle)),
      body: setlistsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.setlistsReadError,
          subtitle: '$error',
        ),
        data: (setlists) {
          if (setlists.isEmpty) {
            return EmptyState(
              icon: Icons.queue_music,
              title: l10n.setlistsEmptyTitle,
              subtitle: l10n.setlistsEmptySubtitle,
              action: FilledButton.icon(
                onPressed: () => _create(context, ref),
                icon: const Icon(Icons.add),
                label: Text(l10n.createSetlist),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: setlists.length,
            separatorBuilder: (_, __) => const Divider(indent: 72),
            itemBuilder: (context, index) {
              final setlist = setlists[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      Theme.of(context).colorScheme.secondaryContainer,
                  child: const Icon(Icons.queue_music, size: 20),
                ),
                title: Text(setlist.title),
                subtitle: Text(l10n.setlistSongs(setlist.count)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/setlists/${setlist.id}'),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _create(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}
