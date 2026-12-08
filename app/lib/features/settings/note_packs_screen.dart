import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/book_titles.dart';
import '../../core/models/song.dart';
import '../../core/providers.dart';
import '../../core/services/note_pack_service.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';
import '../song/note_pack_sheet.dart';

class NotePacksScreen extends ConsumerWidget {
  const NotePacksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(booksProvider);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notesManage)),
      body: booksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.booksOpenError,
          subtitle: '$error',
        ),
        data: (books) => ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: books.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
          itemBuilder: (context, index) {
            final book = books[index];
            return _NotePackTile(
              book: book,
              title: localizedBookTitle(book.prefix, book.title, locale),
            );
          },
        ),
      ),
    );
  }
}

class _NotePackTile extends ConsumerStatefulWidget {
  const _NotePackTile({required this.book, required this.title});

  final BookSummary book;
  final String title;

  @override
  ConsumerState<_NotePackTile> createState() => _NotePackTileState();
}

class _NotePackTileState extends ConsumerState<_NotePackTile> {
  NotePackInfo? _info;
  int _installed = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(notePackServiceProvider);
    final info = await service.info(widget.book.prefix);
    final installed = await service.installedSongs(widget.book.prefix);
    if (!mounted) return;
    setState(() {
      _info = info;
      _installed = installed;
    });
  }

  Future<void> _open() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => NotePackSheet(
        prefix: widget.book.prefix,
        bookTitle: widget.title,
      ),
    );
    await _load();
    ref.invalidate(downloadedNotesProvider);
  }

  String _subtitle(AppLocalizations l10n) {
    final info = _info;
    if (info == null) return l10n.notesUnavailable;
    if (info.bundled) return l10n.notesBundled(info.songCount);
    if (_installed > 0) return l10n.notesReady(_installed);
    if (info.isDownloadable) {
      return '${info.songCount} · ${info.fileCount} PDF';
    }
    return l10n.notesUnavailable;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Text(
          widget.book.prefix,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSecondaryContainer,
          ),
        ),
      ),
      title: Text(widget.title),
      subtitle: Text(_subtitle(l10n)),
      trailing: Icon(
        _info?.isDownloadable == true || _info?.bundled == true
            ? Icons.download_outlined
            : Icons.info_outline,
      ),
      onTap: _open,
    );
  }
}
