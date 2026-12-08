import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/book_titles.dart';
import '../../core/models/song.dart';
import '../../core/providers.dart';
import '../../core/services/update_service.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';

class BooksScreen extends ConsumerStatefulWidget {
  const BooksScreen({super.key});

  @override
  ConsumerState<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends ConsumerState<BooksScreen> {
  @override
  Widget build(BuildContext context) {
    final booksAsync = ref.watch(booksProvider);
    final recentAsync = ref.watch(recentSongsProvider);
    final update = ref.watch(updateControllerProvider).valueOrNull;
    final dismissedVersion =
        ref.watch(dismissedUpdateVersionProvider).valueOrNull;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.booksTitle),
        actions: [
          IconButton(
            tooltip: l10n.settingsTooltip,
            onPressed: () => context.go('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: GestureDetector(
              onTap: () => context.go('/search'),
              child: AbsorbPointer(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: l10n.searchHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  readOnly: true,
                ),
              ),
            ),
          ),
          if (update != null &&
              update.hasUpdate &&
              update.release != null &&
              update.release!.version != dismissedVersion)
            _UpdateBanner(
              check: update,
              onDismiss: () async {
                await ref
                    .read(updateControllerProvider.notifier)
                    .dismiss(update.release!.version);
                ref.invalidate(dismissedUpdateVersionProvider);
              },
            ),
          recentAsync.maybeWhen(
            data: (songs) => songs.isEmpty
                ? const SizedBox.shrink()
                : _RecentStrip(songs: songs),
            orElse: () => const SizedBox.shrink(),
          ),
          Expanded(
            child: booksAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: l10n.booksOpenError,
                subtitle: '$error',
              ),
              data: (books) {
                if (books.isEmpty) {
                  return EmptyState(
                    icon: Icons.library_books_outlined,
                    title: l10n.booksEmptyTitle,
                    subtitle: l10n.booksEmptySubtitle,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: books.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          l10n.booksIntro,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }
                    final book = books[index - 1];
                    return _BookCard(
                      book: book,
                      title: localizedBookTitle(
                        book.prefix,
                        book.title,
                        locale,
                      ),
                      language: localizedLanguage(book.language, locale),
                      songCount: l10n.songsCount(book.songCount),
                      onTap: () => context.push('/library/${book.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentStrip extends StatelessWidget {
  const _RecentStrip({required this.songs});

  final List<SongSummary> songs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: Text(
            l10n.recentlyOpened,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: songs.take(10).length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final song = songs[index];
              return ActionChip(
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    '${song.labelNumber} · ${song.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                onPressed: () => context.push('/song/${song.number}'),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({required this.check, required this.onDismiss});

  final UpdateCheck check;
  final Future<void> Function() onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final release = check.release!;
    return MaterialBanner(
      leading: const Icon(Icons.system_update_alt),
      content: Text(l10n.updateBanner(release.version)),
      actions: [
        TextButton(onPressed: onDismiss, child: Text(l10n.later)),
        FilledButton(
          onPressed: () async {
            final uri = Uri.tryParse(release.url);
            if (uri != null) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
          child: Text(l10n.view),
        ),
      ],
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.title,
    required this.language,
    required this.songCount,
    required this.onTap,
  });

  final BookSummary book;
  final String title;
  final String language;
  final String songCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  book.prefix,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$songCount · $language',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
