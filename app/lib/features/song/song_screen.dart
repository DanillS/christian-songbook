import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/i18n/book_titles.dart';
import '../../core/models/song.dart';
import '../../core/providers.dart';
import '../../core/search/transpose.dart';
import '../../l10n/l10n.dart';
import '../../widgets/empty_state.dart';
import 'audio_bar.dart';
import 'note_pack_sheet.dart';
import 'sheet_export.dart';
import 'sheet_viewer.dart';

class SongScreen extends ConsumerStatefulWidget {
  const SongScreen({super.key, required this.songNumber});

  final int songNumber;

  @override
  ConsumerState<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends ConsumerState<SongScreen> {
  final ScrollController _scroll = ScrollController();
  Timer? _scrollTimer;
  String? _targetKey;
  int? _tempoOverride;
  bool _stage = false;
  bool _showChords = true;
  bool _autoScroll = false;
  double _scale = 1.0;
  double _speed = 28;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(activityRepositoryProvider)
          .touchRecent(widget.songNumber)
          .then((_) => ref.invalidate(recentSongsProvider));
    });
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scroll.dispose();
    if (_stage) {
      WakelockPlus.disable();
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  Future<void> _toggleFavorite() async {
    await ref.read(favoriteRepositoryProvider).toggle(widget.songNumber);
    ref.invalidate(favoritesProvider);
    ref.invalidate(allSongsProvider);
    ref.invalidate(bookSongsProvider);
    ref.invalidate(songDetailProvider(widget.songNumber));
    ref.invalidate(statsProvider);
  }

  String _prefix(SongDetail song) => song.summary.idx.split('-').first;

  List<SheetNote> _combineNotes(
    SongDetail song,
    List<SheetNote> downloaded,
  ) {
    return [
      if (song.sheetAsset != null)
        SheetNote(title: context.l10n.notesChip, asset: song.sheetAsset),
      ...downloaded,
    ];
  }

  Future<void> _openNote(SheetNote note, String title) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SheetViewerScreen(
          asset: note.asset,
          filePath: note.filePath,
          title: title,
        ),
      ),
    );
  }

  Future<void> _openNotes(SongDetail song, List<SheetNote> notes) async {
    if (notes.isEmpty) return;
    if (notes.length == 1) {
      await _openNote(notes.first, song.title);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                context.l10n.notesSheetTitle(song.title),
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final note in notes)
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(note.title),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openNote(note, '${song.title} · ${note.title}');
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openNotePack(SongDetail song) async {
    final locale = Localizations.localeOf(context).languageCode;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => NotePackSheet(
        prefix: _prefix(song),
        bookTitle: localizedBookTitle(
          _prefix(song),
          song.summary.bookTitle ?? '',
          locale,
        ),
      ),
    );
    ref.invalidate(downloadedNotesProvider);
  }

  Future<void> _openSetlists(SongDetail song) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (_) =>
          _AddToSetlistSheet(songNumber: song.number, title: song.title),
    );
    ref.invalidate(setlistsProvider);
    if (!mounted || added != false) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.alreadyInSetlist)),
    );
  }

  Future<void> _editNote(SongDetail song) async {
    final current = await ref.read(activityRepositoryProvider).note(song.number);
    if (!mounted) return;
    final controller = TextEditingController(text: current ?? '');
    final l10n = context.l10n;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.noteEditorTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 5,
          maxLines: 12,
          decoration: InputDecoration(hintText: l10n.noteEditorHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (result == null) return;
    await ref.read(activityRepositoryProvider).saveNote(song.number, result);
    ref.invalidate(songNoteProvider(song.number));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.songNotesSaved)),
      );
    }
  }

  Future<void> _savePerformance(SongDetail song, String key, int tempo) async {
    await ref.read(activityRepositoryProvider).addPerformance(
          song.number,
          key: key,
          tempo: tempo,
        );
    ref.invalidate(performancesProvider(song.number));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.performanceSaved)),
    );
  }

  Future<void> _saveOverrides(String key, int tempo) async {
    await ref.read(activityRepositoryProvider).saveOverride(
          widget.songNumber,
          key: key,
          tempo: tempo,
        );
    ref.invalidate(songOverrideProvider(widget.songNumber));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.preferencesSaved)),
    );
  }

  Future<void> _resetOverrides() async {
    await ref.read(activityRepositoryProvider).saveOverride(widget.songNumber);
    ref.invalidate(songOverrideProvider(widget.songNumber));
    setState(() {
      _targetKey = null;
      _tempoOverride = null;
    });
  }

  Future<void> _shareText(SongDetail song, String key, int tempo) async {
    final l10n = context.l10n;
    final buffer = StringBuffer()
      ..writeln(song.title)
      ..writeln(
        '${song.summary.bookTitle ?? ''} № ${song.summary.labelNumber} · '
        '$key · $tempo bpm',
      )
      ..writeln();
    for (final stanza in song.stanzas) {
      if (stanza.isRefrain) buffer.writeln('${l10n.refrain}:');
      buffer
        ..writeln(stanza.text)
        ..writeln();
    }
    buffer.writeln('https://github.com/DanillS/christian-songbook');
    try {
      await Share.share(buffer.toString(), subject: song.title);
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.shareError('$error'))),
      );
    }
  }

  Future<void> _setStage(bool enabled) async {
    setState(() {
      _stage = enabled;
      if (!enabled) {
        _autoScroll = false;
        _scrollTimer?.cancel();
      }
    });
    if (enabled) {
      await WakelockPlus.enable();
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await WakelockPlus.disable();
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _toggleAutoScroll() {
    if (_autoScroll) {
      _scrollTimer?.cancel();
      setState(() => _autoScroll = false);
      return;
    }
    _scrollTimer?.cancel();
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      final next = _scroll.offset + _speed * 0.05;
      if (next >= max) {
        _scrollTimer?.cancel();
        if (mounted) setState(() => _autoScroll = false);
        return;
      }
      _scroll.jumpTo(next);
    });
    setState(() => _autoScroll = true);
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(songDetailProvider(widget.songNumber));
    final l10n = context.l10n;

    return detailAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.error_outline,
          title: l10n.songOpenError,
          subtitle: '$error',
        ),
      ),
      data: (song) {
        if (song == null) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(
              icon: Icons.music_off_outlined,
              title: l10n.songNotFound,
              subtitle: l10n.songNotFoundSubtitle,
            ),
          );
        }
        return _buildSong(song);
      },
    );
  }

  Widget _buildSong(SongDetail song) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final override =
        ref.watch(songOverrideProvider(widget.songNumber)).valueOrNull;
    final displayedKey = _targetKey ?? override?.key ?? song.key;
    final tempo = _tempoOverride ?? override?.tempo ?? song.summary.tempo;
    final chords = displayedKey == song.key
        ? song.chords
        : transposeProgression(song.chords,
            fromKey: song.key, toKey: displayedKey);
    final onSurface = _stage ? Colors.white : theme.colorScheme.onSurface;
    final muted = _stage ? Colors.white70 : theme.colorScheme.onSurfaceVariant;
    final notes = _combineNotes(
      song,
      ref
              .watch(
                downloadedNotesProvider(
                  '${_prefix(song)}|${song.summary.idx}',
                ),
              )
              .valueOrNull ??
          const [],
    );
    final prefix = _prefix(song);
    final packInfo = ref.watch(notePackInfoProvider(prefix)).valueOrNull;
    final noteText =
        ref.watch(songNoteProvider(widget.songNumber)).valueOrNull;

    final bookTitle = song.summary.bookTitle == null
        ? null
        : localizedBookTitle(prefix, song.summary.bookTitle!, locale);

    return Scaffold(
      backgroundColor: _stage ? Colors.black : null,
      appBar: AppBar(
        backgroundColor: _stage ? Colors.black : null,
        foregroundColor: _stage ? Colors.white : null,
        title: Text('№ ${song.summary.labelNumber}'),
        actions: [
          IconButton(
            tooltip: l10n.favoriteTooltip,
            onPressed: _toggleFavorite,
            icon: Icon(
              song.summary.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: song.summary.isFavorite
                  ? (_stage ? Colors.white : theme.colorScheme.primary)
                  : null,
            ),
          ),
          IconButton(
            tooltip: l10n.addToSetlist,
            onPressed: () => _openSetlists(song),
            icon: const Icon(Icons.playlist_add),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'chords':
                  setState(() => _showChords = !_showChords);
                case 'stage':
                  await _setStage(!_stage);
                case 'bigger':
                  setState(() => _scale = (_scale + 0.1).clamp(0.8, 2.2));
                case 'smaller':
                  setState(() => _scale = (_scale - 0.1).clamp(0.8, 2.2));
                case 'reset':
                  setState(() => _scale = 1.0);
                case 'sheet':
                  await _openNotes(song, notes);
                case 'notePack':
                  await _openNotePack(song);
                case 'note':
                  await _editNote(song);
                case 'performance':
                  await _savePerformance(song, displayedKey, tempo);
                case 'history':
                  await _showPerformanceHistory(song);
                case 'savePrefs':
                  await _saveOverrides(displayedKey, tempo);
                case 'resetPrefs':
                  await _resetOverrides();
                case 'text':
                  await _shareText(song, displayedKey, tempo);
                case 'pdf':
                  try {
                    await SheetExporter.share(
                      song,
                      key: displayedKey,
                      labels: SheetLabels(
                        key: l10n.keyLabel,
                        chords: l10n.chordsLabel,
                        refrain: l10n.refrain,
                        collection: l10n.collectionFallback,
                        offline: l10n.offlineVersion,
                      ),
                    );
                  } catch (error) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.pdfError('$error'))),
                    );
                  }
              }
            },
            itemBuilder: (context) => [
              if (song.chords.isNotEmpty)
                PopupMenuItem(
                  value: 'chords',
                  child: Text(
                    _showChords ? l10n.hideChords : l10n.showChords,
                  ),
                ),
              if (notes.isNotEmpty)
                PopupMenuItem(
                  value: 'sheet',
                  child: Text(l10n.openNotes),
                ),
              if (packInfo?.isDownloadable == true || packInfo?.bundled == true)
                PopupMenuItem(
                  value: 'notePack',
                  child: Text(l10n.downloadNotes),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'stage',
                child: Text(_stage ? l10n.exitStageMode : l10n.stageMode),
              ),
              PopupMenuItem(
                value: 'note',
                child: Text(l10n.songNotes),
              ),
              PopupMenuItem(
                value: 'performance',
                child: Text(l10n.performanceMark),
              ),
              PopupMenuItem(
                value: 'history',
                child: Text(l10n.performanceHistory),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'savePrefs',
                child: Text(l10n.saveSongSettings),
              ),
              if (override != null && !override.isEmpty)
                PopupMenuItem(
                  value: 'resetPrefs',
                  child: Text(l10n.resetOverrides),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'text',
                child: Text(l10n.shareSong),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: Text(l10n.sharePdf),
              ),
              PopupMenuItem(
                value: 'bigger',
                child: Text(l10n.biggerText),
              ),
              PopupMenuItem(
                value: 'smaller',
                child: Text(l10n.smallerText),
              ),
              PopupMenuItem(
                value: 'reset',
                child: Text(l10n.resetSize),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          if (bookTitle != null) ...[
            Text(
              bookTitle,
              style: theme.textTheme.labelMedium?.copyWith(
                color: muted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            song.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: onSurface,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          if (song.translated) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.translate,
                  size: 14,
                  color: muted,
                ),
                const SizedBox(width: 4),
                Text(
                  l10n.machineTranslation,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            song.summary.tags
                .map((tag) => localizedTag(tag, locale))
                .join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          if (song.credit != null && song.credit!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              song.credit!,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
          if (song.chords.isNotEmpty ||
              notes.isNotEmpty ||
              packInfo?.isDownloadable == true) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (song.chords.isNotEmpty) ...[
                  _KeyPicker(
                    value: displayedKey,
                    onChanged: (key) => setState(() => _targetKey = key),
                    stage: _stage,
                  ),
                  Chip(label: Text(l10n.tempoBpm(tempo))),
                  if (displayedKey != song.key)
                    ActionChip(
                      avatar: const Icon(Icons.undo, size: 16),
                      label: Text(l10n.revertKey(song.key)),
                      onPressed: () => setState(() => _targetKey = null),
                    ),
                ],
                if (notes.isNotEmpty)
                  ActionChip(
                    avatar:
                        const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: Text(l10n.notesCount(notes.length)),
                    onPressed: () => _openNotes(song, notes),
                  )
                else if (packInfo?.isDownloadable == true)
                  ActionChip(
                    avatar: const Icon(Icons.download, size: 16),
                    label: Text(l10n.downloadNotes),
                    onPressed: () => _openNotePack(song),
                  )
                else if (packInfo?.bundled != true)
                  ActionChip(
                    avatar: const Icon(Icons.info_outline, size: 16),
                    label: Text(l10n.notesUnavailable),
                    onPressed: () => _openNotePack(song),
                  ),
              ],
            ),
          ],
          if (_showChords && chords.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: chords
                  .map(
                    (chord) => Chip(
                      label: Text(
                        chord,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: _stage
                          ? Colors.white24
                          : theme.colorScheme.secondaryContainer,
                      labelStyle: TextStyle(
                        color: _stage
                            ? Colors.white
                            : theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (noteText != null && noteText.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              color: _stage ? Colors.white10 : null,
              child: ListTile(
                leading: Icon(
                  Icons.sticky_note_2_outlined,
                  color: _stage ? Colors.white70 : null,
                ),
                title: Text(
                  l10n.songNotes,
                  style: TextStyle(color: onSurface),
                ),
                subtitle: Text(
                  noteText,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: muted),
                ),
                trailing: Icon(
                  Icons.edit_outlined,
                  color: _stage ? Colors.white70 : null,
                ),
                onTap: () => _editNote(song),
              ),
            ),
          ],
          if (song.audioAsset != null) ...[
            const SizedBox(height: 16),
            AudioBar(asset: song.audioAsset!, stage: _stage),
          ],
          const SizedBox(height: 24),
          ...song.stanzas.map(
            (stanza) => _StanzaBlock(
              stanza: stanza,
              scale: _scale,
              stage: _stage,
              color: onSurface,
              refrainLabel: l10n.refrain,
            ),
          ),
        ],
      ),
      bottomNavigationBar: _stage
          ? _StageBar(
              autoScroll: _autoScroll,
              speed: _speed,
              onToggleScroll: _toggleAutoScroll,
              onSlower: () =>
                  setState(() => _speed = (_speed - 6).clamp(10, 120)),
              onFaster: () =>
                  setState(() => _speed = (_speed + 6).clamp(10, 120)),
              onExit: () => _setStage(false),
              l10n: l10n,
            )
          : null,
    );
  }

  Future<void> _showPerformanceHistory(SongDetail song) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _PerformanceSheet(songNumber: song.number),
    );
  }
}

class _StageBar extends StatelessWidget {
  const _StageBar({
    required this.autoScroll,
    required this.speed,
    required this.onToggleScroll,
    required this.onSlower,
    required this.onFaster,
    required this.onExit,
    required this.l10n,
  });

  final bool autoScroll;
  final double speed;
  final VoidCallback onToggleScroll;
  final VoidCallback onSlower;
  final VoidCallback onFaster;
  final VoidCallback onExit;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        color: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            IconButton(
              color: Colors.white,
              tooltip:
                  autoScroll ? l10n.autoscrollStop : l10n.autoscrollStart,
              onPressed: onToggleScroll,
              icon: Icon(
                autoScroll ? Icons.pause_circle : Icons.play_circle,
              ),
            ),
            IconButton(
              color: Colors.white,
              onPressed: onSlower,
              icon: const Icon(Icons.remove),
            ),
            Text(
              l10n.stageSpeed(speed.round().toString()),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            IconButton(
              color: Colors.white,
              onPressed: onFaster,
              icon: const Icon(Icons.add),
            ),
            const Spacer(),
            Text(
              l10n.stageKeepAwake,
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
            IconButton(
              color: Colors.white,
              tooltip: l10n.exitStageMode,
              onPressed: onExit,
              icon: const Icon(Icons.fullscreen_exit),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyPicker extends StatelessWidget {
  const _KeyPicker({
    required this.value,
    required this.onChanged,
    required this.stage,
  });

  final String value;
  final ValueChanged<String?> onChanged;
  final bool stage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: stage
            ? Colors.white12
            : Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
          items: kAllKeys
              .map(
                (key) => DropdownMenuItem(
                  value: key,
                  child: Text(
                    context.l10n.keyPicker(key),
                    style: TextStyle(color: stage ? Colors.white : null),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _StanzaBlock extends StatelessWidget {
  const _StanzaBlock({
    required this.stanza,
    required this.scale,
    required this.stage,
    required this.color,
    required this.refrainLabel,
  });

  final Stanza stanza;
  final double scale;
  final bool stage;
  final Color color;
  final String refrainLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 18 * scale,
      height: 1.55,
      color: color,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: stanza.lines
          .map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                line,
                style: stanza.isRefrain
                    ? textStyle?.copyWith(fontWeight: FontWeight.w600)
                    : textStyle,
              ),
            ),
          )
          .toList(),
    );

    if (!stanza.isRefrain) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: content,
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: stage
            ? Colors.white10
            : theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            refrainLabel.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 1.4,
              color: stage ? Colors.white70 : theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          content,
        ],
      ),
    );
  }
}

class _PerformanceSheet extends ConsumerWidget {
  const _PerformanceSheet({required this.songNumber});

  final int songNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(performancesProvider(songNumber));
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.performanceHistory, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            historyAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Text('$error'),
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      l10n.noPerformances,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final date = item.performedAt.toLocal();
                      final formatted = '${date.day.toString().padLeft(2, '0')}.'
                          '${date.month.toString().padLeft(2, '0')}.'
                          '${date.year}';
                      return ListTile(
                        leading: const Icon(Icons.event_available),
                        title: Text(
                          l10n.performanceEntry(
                            formatted,
                            item.key,
                            item.tempo,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AddToSetlistSheet extends ConsumerWidget {
  const _AddToSetlistSheet({required this.songNumber, required this.title});

  final int songNumber;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setlistsAsync = ref.watch(setlistsProvider);
    final l10n = context.l10n;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.setlistAddTitle(title),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            setlistsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Text('$error'),
              data: (setlists) => Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ...setlists.map(
                      (setlist) => ListTile(
                        leading: const Icon(Icons.queue_music),
                        title: Text(setlist.title),
                        subtitle: Text(l10n.setlistSongs(setlist.count)),
                        onTap: () async {
                          final added = await ref
                              .read(setlistRepositoryProvider)
                              .addSong(setlist.id, songNumber);
                          ref.invalidate(setlistItemsProvider(setlist.id));
                          ref.invalidate(setlistsProvider);
                          if (context.mounted) {
                            Navigator.of(context).pop(added);
                          }
                        },
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.add),
                      title: Text(l10n.newSetlist),
                      onTap: () async {
                        final name = await _askTitle(context);
                        if (name == null || name.trim().isEmpty) return;
                        final repo = ref.read(setlistRepositoryProvider);
                        final id = await repo.create(name.trim());
                        final added = await repo.addSong(id, songNumber);
                        ref.invalidate(setlistItemsProvider(id));
                        ref.invalidate(setlistsProvider);
                        if (context.mounted) {
                          Navigator.of(context).pop(added);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> _askTitle(BuildContext context) {
  final controller = TextEditingController();
  final l10n = context.l10n;
  return showDialog<String>(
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
}
