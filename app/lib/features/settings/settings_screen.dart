import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/sync_messages.dart';
import '../../core/providers.dart';
import '../../core/services/update_service.dart';
import '../../l10n/l10n.dart';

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
    final l10n = context.l10n;
    outcome.when(
      data: (summary) => _showMessage(
        summary == null
            ? l10n.serverConnected
            : localizeSyncSummary(l10n, summary),
      ),
      error: (error, _) => _showMessage(
        l10n.connectFailed(localizeApiError(l10n, error)),
      ),
      loading: () {},
    );
  }

  Future<void> _sync() async {
    await ref.read(syncControllerProvider.notifier).sync();
    if (!mounted) return;
    final outcome = ref.read(syncControllerProvider);
    final l10n = context.l10n;
    outcome.when(
      data: (summary) => _showMessage(
        summary == null ? l10n.syncDone : localizeSyncSummary(l10n, summary),
      ),
      error: (error, _) => _showMessage(
        l10n.syncFailed(localizeApiError(l10n, error)),
      ),
      loading: () {},
    );
  }

  Future<void> _checkUpdates() async {
    await ref.read(updateControllerProvider.notifier).check(force: true);
    if (!mounted) return;
    final l10n = context.l10n;
    final state = ref.read(updateControllerProvider);
    state.when(
      data: (check) {
        if (check == null) return;
        if (check.hasUpdate) {
          _showUpdateDialog(check);
        } else if (check.error != null) {
          _showMessage(l10n.updateCheckFailed(check.error!));
        } else {
          _showMessage(l10n.upToDate);
        }
      },
      error: (error, _) => _showMessage(l10n.updateCheckFailed('$error')),
      loading: () {},
    );
  }

  Future<void> _showUpdateDialog(UpdateCheck check) async {
    final l10n = context.l10n;
    final release = check.release!;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.updateAvailable(release.version)),
        content: Text(l10n.updateAvailableBody(release.version)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.later),
          ),
          FilledButton(
            onPressed: () async {
              final uri = Uri.tryParse(release.url);
              if (uri != null) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            child: Text(l10n.openRelease),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final themeMode = ref.watch(themeModeProvider);
    final statsAsync = ref.watch(statsProvider);
    final database = ref.watch(databaseProvider);
    final session = ref.watch(serverSessionProvider);
    final syncState = ref.watch(syncControllerProvider);
    final pendingAsync = ref.watch(pendingSubmissionsProvider);
    final recentAsync = ref.watch(recentSongsProvider);
    final updateState = ref.watch(updateControllerProvider);
    final localeCode =
        ref.watch(localeControllerProvider)?.languageCode ?? 'system';
    final version = ref.watch(appVersionProvider).valueOrNull ?? '…';

    ref.listen(serverSessionProvider, (previous, next) {
      if (_url.text.isEmpty && next.baseUrl.isNotEmpty) {
        _url.text = next.baseUrl;
      }
    });

    final lastSync = database.meta('last_sync');

    String updateSubtitle() {
      return updateState.when(
        loading: () => l10n.checkingUpdates,
        error: (error, _) => l10n.updateCheckFailed('$error'),
        data: (check) {
          if (check == null) return l10n.checkUpdates;
          if (check.hasUpdate) {
            return l10n.updateAvailable(check.release!.version);
          }
          if (check.error != null) {
            return l10n.updateCheckFailed(check.error!);
          }
          return l10n.upToDate;
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.appearance, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: const Icon(Icons.brightness_auto),
                        label: Text(l10n.themeSystem),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: const Icon(Icons.light_mode),
                        label: Text(l10n.themeLight),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: const Icon(Icons.dark_mode),
                        label: Text(l10n.themeDark),
                      ),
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.languageSection, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    l10n.languageHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: localeCode,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.translate),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'system',
                        child: Text(l10n.languageSystem),
                      ),
                      DropdownMenuItem(
                        value: 'ru',
                        child: Text(l10n.languageRussian),
                      ),
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(l10n.languageEnglish),
                      ),
                      DropdownMenuItem(
                        value: 'zh',
                        child: Text(l10n.languageChinese),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(localeControllerProvider.notifier)
                            .setCode(value);
                      }
                    },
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
                  Text(l10n.serverSection, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    l10n.serverDescription,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _url,
                    decoration: InputDecoration(
                      labelText: l10n.apiAddress,
                      hintText: 'http://10.0.2.2:8787',
                      prefixIcon: const Icon(Icons.dns_outlined),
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
                              ? l10n.connectedAs(
                                  session.userId ??
                                      (session.deviceId.length > 8
                                          ? session.deviceId.substring(0, 8)
                                          : session.deviceId),
                                )
                              : l10n.notConnected,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (lastSync != null)
                        Text(
                          l10n.lastSync(_formatLastSync(lastSync)),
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
                        l10n.syncFailed(
                          localizeApiError(l10n, syncState.error!),
                        ),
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
                        label: Text(l10n.connect),
                      ),
                      OutlinedButton.icon(
                        onPressed: syncState.isLoading ? null : _sync,
                        icon: const Icon(Icons.cloud_sync),
                        label: Text(l10n.sync),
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
                  title: Text(l10n.mySubmissions),
                  subtitle: pendingAsync.when(
                    loading: () => const Text('…'),
                    error: (_, __) => Text(l10n.localQueue),
                    data: (count) => Text(
                      count == 0
                          ? l10n.noActiveSubmissions
                          : l10n.queuedSubmissions(count),
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/submissions'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.library_add_outlined),
                  title: Text(l10n.proposeSong),
                  subtitle: Text(l10n.proposeSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/submissions/new'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(l10n.recentlyOpened),
                  subtitle: recentAsync.maybeWhen(
                    data: (songs) => Text(
                      songs.isEmpty
                          ? l10n.recentEmpty
                          : l10n.songsCount(songs.length),
                    ),
                    orElse: () => const Text('…'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/recent'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: Text(l10n.notesManage),
                  subtitle: Text(l10n.notesPacksHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/notes'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.system_update_alt),
              title: Text(l10n.checkUpdates),
              subtitle: Text(updateSubtitle()),
              trailing: updateState.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              onTap: updateState.isLoading ? null : _checkUpdates,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.contentSection, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  statsAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, _) => Text('$error'),
                    data: (stats) => Column(
                      children: [
                        _row(theme, l10n.statBooks, '${stats['books']}'),
                        _row(theme, l10n.statSongs, '${stats['songs']}'),
                        _row(theme, l10n.statStanzas, '${stats['stanzas']}'),
                        _row(theme, l10n.statTags, '${stats['tags']}'),
                        _row(
                          theme,
                          l10n.statFavorites,
                          '${stats['favorites']}',
                        ),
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
                  Text(l10n.aboutTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    l10n.aboutBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _row(theme, l10n.versionLabel, version),
                  _row(
                    theme,
                    l10n.schemaLabel,
                    database.meta('schema') ?? '—',
                  ),
                  _row(theme, l10n.formatLabel, l10n.formatValue),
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
