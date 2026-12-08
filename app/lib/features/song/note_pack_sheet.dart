import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/services/note_pack_service.dart';
import '../../l10n/l10n.dart';

/// Bottom sheet that explains which sheets a book has and offers the optional
/// downloadable pack.  Only real PDF scores are ever listed.
class NotePackSheet extends ConsumerStatefulWidget {
  const NotePackSheet({
    super.key,
    required this.prefix,
    required this.bookTitle,
  });

  final String prefix;
  final String bookTitle;

  @override
  ConsumerState<NotePackSheet> createState() => _NotePackSheetState();
}

class _NotePackSheetState extends ConsumerState<NotePackSheet> {
  NotePackInfo? _info;
  int _installed = 0;
  bool _loading = true;
  bool _downloading = false;
  int _received = 0;
  int? _total;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final service = ref.read(notePackServiceProvider);
      final info = await service.info(widget.prefix);
      final installed = await service.installedSongs(widget.prefix);
      if (!mounted) return;
      setState(() {
        _info = info;
        _installed = installed;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _download() async {
    setState(() {
      _downloading = true;
      _error = null;
      _received = 0;
      _total = null;
    });
    try {
      final count = await ref.read(notePackServiceProvider).download(
        widget.prefix,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
          });
        },
      );
      ref.invalidate(downloadedNotesProvider);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _installed = count;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.notesReady(count))),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = error;
      });
    }
  }

  String _size(int bytes) {
    if (bytes <= 0) return '—';
    final mb = bytes / (1024 * 1024);
    if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
    return '${(bytes / 1024).round()} KB';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final info = _info;
    final unavailable = info == null ||
        (!info.bundled && !info.isDownloadable && _installed == 0);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.picture_as_pdf_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.notesForBook(widget.bookTitle),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (unavailable) ...[
              Text(
                l10n.notesUnavailable,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.notesUnavailableBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              Text(
                info.bundled
                    ? l10n.notesBundled(info.songCount)
                    : l10n.notesReady(_installed > 0
                        ? _installed
                        : info.songCount),
                style: theme.textTheme.bodyMedium,
              ),
              if (info.isDownloadable && !info.bundled) ...[
                const SizedBox(height: 4),
                Text(
                  '${info.songCount} · ${info.fileCount} PDF · ${_size(info.bytes)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                l10n.notesPacksHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (info.isDownloadable && !info.bundled) ...[
                const SizedBox(height: 16),
                if (_downloading) ...[
                  LinearProgressIndicator(
                    value: _total != null && _total! > 0
                        ? (_received / _total!).clamp(0.0, 1.0)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.notesDownloading, style: theme.textTheme.bodySmall),
                ] else
                  FilledButton.icon(
                    onPressed: _download,
                    icon: const Icon(Icons.download),
                    label: Text(l10n.downloadNotes),
                  ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error is NotePackException
                    ? l10n.notesDownloadError('$_error')
                    : l10n.notesDownloadError('$_error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
