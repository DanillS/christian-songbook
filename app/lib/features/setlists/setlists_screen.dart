import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../widgets/empty_state.dart';

class SetlistsScreen extends ConsumerWidget {
  const SetlistsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Новая подборка'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Например: Пасхальное служение'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Создать'),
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

    return Scaffold(
      appBar: AppBar(title: const Text('Мои подборки')),
      body: setlistsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Ошибка чтения подборок',
          subtitle: '$error',
        ),
        data: (setlists) {
          if (setlists.isEmpty) {
            return EmptyState(
              icon: Icons.queue_music,
              title: 'Подборок пока нет',
              subtitle:
                  'Соберите порядок песен для служения: добавляйте песни из карточки песни или создайте подборку здесь.',
              action: FilledButton.icon(
                onPressed: () => _create(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Создать подборку'),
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
                  backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                  child: const Icon(Icons.queue_music, size: 20),
                ),
                title: Text(setlist.title),
                subtitle: Text('${setlist.count} песен'),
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
