import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _url = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The session is loaded asynchronously at startup.  If it is already
    // available before this screen is built, `ref.listen` will never fire,
    // so seed the field here as well.
    _url.text = ref.read(serverSessionProvider).baseUrl;
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _connect() async {
    await ref.read(syncControllerProvider.notifier).connect(_url.text);
    if (!mounted) return;
    final outcome = ref.read(syncControllerProvider);
    outcome.when(
      data: (summary) => _showMessage(summary?.message ?? 'Сервер подключён.'),
      error: (error, _) => _showMessage('Не удалось подключиться: $error'),
      loading: () {},
    );
  }

  Future<void> _sync() async {
    await ref.read(syncControllerProvider.notifier).sync();
    if (!mounted) return;
    final outcome = ref.read(syncControllerProvider);
    outcome.when(
      data: (summary) => _showMessage(summary?.message ?? 'Готово.'),
      error: (error, _) => _showMessage('Ошибка синхронизации: $error'),
      loading: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final statsAsync = ref.watch(statsProvider);
    final database = ref.watch(databaseProvider);
    final session = ref.watch(serverSessionProvider);
    final syncState = ref.watch(syncControllerProvider);
    final pendingAsync = ref.watch(pendingSubmissionsProvider);

    ref.listen(serverSessionProvider, (previous, next) {
      if (_url.text.isEmpty && next.baseUrl.isNotEmpty) {
        _url.text = next.baseUrl;
      }
    });

    final lastSync = database.meta('last_sync');

    return Scaffold(
      appBar: AppBar(title: const Text('Ещё')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Оформление', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto),
                          label: Text('Система')),
                      ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode),
                          label: Text('Светлая')),
                      ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode),
                          label: Text('Тёмная')),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) => ref
                        .read(themeModeProvider.notifier)
                        .set(selection.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Сервер', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Приложение работает офлайн. Сервер нужен только для синхронизации '
                    'избранного и сборников и для отправки заявок редактору.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _url,
                    decoration: const InputDecoration(
                      labelText: 'Адрес API',
                      hintText: 'http://10.0.2.2:8787',
                      prefixIcon: Icon(Icons.dns_outlined),
                    ),
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        session.isAuthorized
                            ? Icons.cloud_done
                            : Icons.cloud_off,
                        size: 16,
                        color: session.isAuthorized
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          session.isAuthorized
                              ? 'Подключено · ${session.userId ?? (session.deviceId.length > 8 ? session.deviceId.substring(0, 8) : session.deviceId)}'
                              : 'Не подключено',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (lastSync != null)
                        Text(
                          'синк: ${_formatLastSync(lastSync)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (syncState.isLoading) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                  ],
                  if (syncState.hasError)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${syncState.error}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: syncState.isLoading ? null : _connect,
                        icon: const Icon(Icons.login),
                        label: const Text('Подключить'),
                      ),
                      OutlinedButton.icon(
                        onPressed: syncState.isLoading ? null : _sync,
                        icon: const Icon(Icons.cloud_sync),
                        label: const Text('Синхронизировать'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.outbox_outlined),
                  title: const Text('Мои заявки'),
                  subtitle: pendingAsync.when(
                    loading: () => const Text('…'),
                    error: (_, __) => const Text('Локальная очередь'),
                    data: (count) => Text(
                      count == 0 ? 'Нет активных заявок' : 'В очереди: $count',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/submissions'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.library_add_outlined),
                  title: const Text('Предложить песню'),
                  subtitle: const Text('Текст или перевод — редактор проверит'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/submissions/new'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Контент', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  statsAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, _) => Text('Ошибка: $error'),
                    data: (stats) => Column(
                      children: [
                        _row(theme, 'Песен', '${stats['songs']}'),
                        _row(theme, 'Куплетов', '${stats['stanzas']}'),
                        _row(theme, 'Тем', '${stats['tags']}'),
                        _row(theme, 'В избранном', '${stats['favorites']}'),
                        _row(theme, 'Сборник',
                            database.meta('collection_title') ?? '—'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('О приложении', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Сборник работает без интернета: тексты, поиск, избранное и сборники хранятся на устройстве. '
                    'Поиск по смыслу считается локально (ONNX rubert-tiny2, с откатом на TF-IDF), без отправки данных в сеть.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _row(theme, 'Версия', '0.4.2'),
                  _row(theme, 'Схема данных', database.meta('schema') ?? '—'),
                  _row(theme, 'Формат', 'пакеты контента + локальная БД'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Formats the stored ISO timestamp defensively: a truncated or legacy value
  /// must never crash the settings screen.
  String _formatLastSync(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    final local = parsed.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}.${two(local.month)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  Widget _row(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
