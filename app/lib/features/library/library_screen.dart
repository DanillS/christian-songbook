import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/book_titles.dart';
import '../../core/models/song.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/song_tile.dart';
import '../song/note_pack_sheet.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String? _tag;

  void _openNotes(BookSummary book) {
    final locale = Localizations.localeOf(context).languageCode;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => NotePackSheet(
        prefix: book.prefix,
        bookTitle: localizedBookTitle(book.prefix, book.title, locale),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(bookSongsProvider(widget.bookId));
    final tagsAsync = ref.watch(bookTagsProvider(widget.bookId));
    final books = ref.watch(booksProvider).valueOrNull ?? const [];
    final book = books.where((item) => item.id == widget.bookId).firstOrNull;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final title = book == null
        ? l10n.collectionFallback
        : localizedBookTitle(book.prefix, book.title, locale);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (book != null)
              Text(
                l10n.bookSubtitle(book.prefix, book.songCount),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
          ],
        ),
        actions: [
          if (book != null)
            IconButton(
              tooltip: l10n.notesChip,
              onPressed: () => _openNotes(book),
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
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
          tagsAsync.maybeWhen(
            data: (tags) => SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: tags.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final tag = index == 0 ? null : tags[index - 1];
                  return FilterChip(
                    label: Text(
                      tag == null ? l10n.all : localizedTag(tag, locale),
                    ),
                    selected: _tag == tag,
                    onSelected: (_) => setState(() => _tag = tag),
                  );
                },
              ),
            ),
            orElse: () => const SizedBox(height: 44),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: songsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: l10n.libraryOpenError,
                subtitle: '$error',
              ),
              data: (songs) {
                final filtered = _tag == null
                    ? songs
                    : songs.where((s) => s.tags.contains(_tag)).toList();
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.music_off_outlined,
                    title: l10n.libraryEmptyTitle,
                    subtitle: l10n.libraryEmptySubtitle,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(indent: 76),
                  itemBuilder: (context, index) =>
                      SongTile(song: filtered[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
