import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/providers.dart';
import '../../core/services/note_import_service.dart';
import '../../core/services/note_pack_service.dart';
import '../../l10n/l10n.dart';

/// Bottom sheet that explains which sheets a book has and offers the optional
/// downloadable pack.  Only real PDF scores are ever listed.
class NotePackSheet extends ConsumerStatefulWidget {
  const NotePackSheet({
    super.key,
    required this.prefix,
    required this.bookTitle,
    this.idx,
    this.songTitle,
    this.songNumber,
  });

  final String prefix;
  final String bookTitle;
  final String? idx;
  final String? songTitle;
  final int? songNumber;

  @override
  ConsumerState<NotePackSheet> createState() => _NotePackSheetState();
}

class _NotePackSheetState extends ConsumerState<NotePackSheet> {
  NotePackInfo? _info;
  int _installed = 0;
  int _installedForSong = 0;
  bool _loading = true;
  bool _downloading = false;
  bool _downloadingSong = false;
  int _received = 0;
  int? _total;
  Object? _error;
  int _customCount = 0;
  bool _importing = false;
  int _importDone = 0;
  int _importTotal = 0;
  Object? _importError;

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
      final installedForSong = widget.idx == null
          ? 0
          : await service.installedForSong(widget.prefix, widget.idx!);
      final custom = widget.songNumber == null
          ? 0
          : (await ref
                  .read(noteImportServiceProvider)
                  .notes(widget.songNumber!))
              .length;
      if (!mounted) return;
      setState(() {
        _info = info;
        _installed = installed;
        _installedForSong = installedForSong;
        _customCount = custom;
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
    await WakelockPlus.enable();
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
      final installedForSong = widget.idx == null
          ? 0
          : await ref
              .read(notePackServiceProvider)
              .installedForSong(widget.prefix, widget.idx!);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _installed = count;
        _installedForSong = installedForSong;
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
    } finally {
      await WakelockPlus.disable();
    }
  }

  Future<void> _downloadSong() async {
    final idx = widget.idx;
    if (idx == null) return;
    setState(() {
      _downloadingSong = true;
      _error = null;
      _received = 0;
      _total = null;
    });
    await WakelockPlus.enable();
    try {
      final count = await ref.read(notePackServiceProvider).downloadSong(
        widget.prefix,
        idx,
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
      final installed =
          await ref.read(notePackServiceProvider).installedSongs(widget.prefix);
      if (!mounted) return;
      setState(() {
        _downloadingSong = false;
        _installedForSong = count;
        _installed = installed;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.notesSongReady(count))),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _downloadingSong = false;
        _error = error;
      });
    } finally {
      await WakelockPlus.disable();
    }
  }

  Future<void> _importLink() async {
    final songNumber = widget.songNumber;
    if (songNumber == null) return;
    final l10n = context.l10n;
    final controller = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.noteImportTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: l10n.noteImportField,
            helperText: l10n.noteImportHint,
            helperMaxLines: 4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(l10n.noteImportAction),
          ),
        ],
      ),
    );
    controller.dispose();
    if (url == null || url.trim().isEmpty || !mounted) return;

    setState(() {
      _importing = true;
      _importError = null;
      _importDone = 0;
      _importTotal = 0;
    });
    await WakelockPlus.enable();
    try {
      final count = await ref.read(noteImportServiceProvider).import(
        songNumber,
        url,
        onProgress: (done, total) {
          if (!mounted) return;
          setState(() {
            _importDone = done;
            _importTotal = total;
          });
        },
      );
      ref.invalidate(customNotesProvider(songNumber));
      if (!mounted) return;
      setState(() {
        _importing = false;
        _customCount = count;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.noteImportReady(count))),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _importing = false;
        _importError = error;
      });
    } finally {
      await WakelockPlus.disable();
    }
  }

  Future<void> _removeImported() async {
    final songNumber = widget.songNumber;
    if (songNumber == null) return;
    await ref.read(noteImportServiceProvider).remove(songNumber);
    ref.invalidate(customNotesProvider(songNumber));
    if (!mounted) return;
    setState(() => _customCount = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.noteImportRemoved)),
    );
  }

  String _importErrorText(Object error) {
    final l10n = context.l10n;
    final code = error is NoteImportException ? error.code : '$error';
    if (code.startsWith('http-')) {
      return l10n.noteImportHttp(code.substring(5));
    }
    return switch (code) {
      'invalid-url' => l10n.noteImportInvalidUrl,
      'no-pdf' => l10n.noteImportNoPdf,
      'too-many-pdfs' => l10n.noteImportTooMany,
      'not-a-pdf' => l10n.noteImportNotPdf,
      _ => l10n.noteImportError(code),
    };
  }

  String _packErrorText(Object error) {
    final code = error is NotePackException ? error.message : '$error';
    if (code == 'checksum') return context.l10n.notesChecksumError;
    return context.l10n.notesDownloadError(code);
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
      child: SingleChildScrollView(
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
              if (info.bundled)
                Text(
                  l10n.notesBundled(info.songCount),
                  style: theme.textTheme.bodyMedium,
                )
              else ...[
                Text(
                  _installed > 0
                      ? l10n.notesReady(_installed)
                      : '${info.songCount} · ${info.fileCount} PDF · ${_size(info.bytes)}',
                  style: theme.textTheme.bodyMedium,
                ),
                if (widget.idx != null && _installedForSong > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.notesSongAvailable(_installedForSong),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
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
                if (_downloading || _downloadingSong) ...[
                  LinearProgressIndicator(
                    value: _total != null && _total! > 0
                        ? (_received / _total!).clamp(0.0, 1.0)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _downloadingSong
                        ? l10n.notesSongDownloading
                        : l10n.notesDownloading,
                    style: theme.textTheme.bodySmall,
                  ),
                ] else ...[
                  if (widget.idx != null && _installedForSong == 0)
                    FilledButton.icon(
                      onPressed: _downloadSong,
                      icon: const Icon(Icons.download),
                      label: Text(l10n.downloadSongNotes),
                    )
                  else if (widget.idx == null)
                    FilledButton.icon(
                      onPressed: _download,
                      icon: const Icon(Icons.download),
                      label: Text(l10n.downloadNotes),
                    ),
                  if (widget.idx != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _download,
                      icon: const Icon(Icons.library_books_outlined),
                      label: Text(
                        '${l10n.downloadWholePack} · ${_size(info.bytes)}',
                      ),
                    ),
                  ],
                ],
              ],
            ],
            if (widget.idx != null && widget.songNumber != null) ...[
              const Divider(height: 28),
              Text(
                l10n.noteImportTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.noteImportHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (_importing) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: _importTotal > 0
                      ? (_importDone / _importTotal).clamp(0.0, 1.0)
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  _importTotal > 0
                      ? '${l10n.noteImporting} $_importDone / $_importTotal'
                      : l10n.noteImporting,
                  style: theme.textTheme.bodySmall,
                ),
              ] else ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _importLink,
                  icon: const Icon(Icons.link),
                  label: Text(l10n.noteImportAction),
                ),
                if (_customCount > 0)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.noteImportAvailable(_customCount),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _removeImported,
                        child: Text(l10n.noteImportRemove),
                      ),
                    ],
                  ),
              ],
              if (_importError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _importErrorText(_importError!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _packErrorText(_error!),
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
