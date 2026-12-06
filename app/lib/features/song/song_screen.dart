import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/song.dart';
import '../../core/providers.dart';
import '../../core/search/transpose.dart';
import '../../widgets/empty_state.dart';
import 'audio_bar.dart';
import 'sheet_export.dart';
import 'sheet_viewer.dart';

class SongScreen extends ConsumerStatefulWidget {
  const SongScreen({super.key, required this.songNumber});

  final int songNumber;

  @override
  ConsumerState<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends ConsumerState<SongScreen> {
  String? _targetKey;
  bool _stage = false;
  bool _showChords = true;
  double _scale = 1.0;

  Future<void> _toggleFavorite() async {
    await ref.read(favoriteRepositoryProvider).toggle(widget.songNumber);
    ref.invalidate(favoritesProvider);
    ref.invalidate(allSongsProvider);
    ref.invalidate(bookSongsProvider);
    ref.invalidate(songDetailProvider(widget.songNumber));
    ref.invalidate(statsProvider);
  }

  Future<void> _openSheet(SongDetail song) async {
    final asset = song.sheetAsset;
    if (asset == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SheetViewerScreen(asset: asset, title: song.title),
      ),
    );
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
      const SnackBar(content: Text('Эта песня уже есть в подборке')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(songDetailProvider(widget.songNumber));

    return detailAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Не удалось открыть песню',
          subtitle: '$error',
        ),
      ),
      data: (song) {
        if (song == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.music_off_outlined,
              title: 'Песня не найдена',
              subtitle: 'Возможно, каталог обновился. Вернитесь к списку.',
            ),
          );
        }
        return _buildSong(song);
      },
    );
  }

  Widget _buildSong(SongDetail song) {
    final theme = Theme.of(context);
    final displayedKey = _targetKey ?? song.key;
    final chords = displayedKey == song.key
        ? song.chords
        : transposeProgression(song.chords,
            fromKey: song.key, toKey: displayedKey);
    final onSurface = _stage ? Colors.white : theme.colorScheme.onSurface;
    final muted = _stage ? Colors.white70 : theme.colorScheme.onSurfaceVariant;

    return Scaffold(
      backgroundColor: _stage ? Colors.black : null,
      appBar: AppBar(
        backgroundColor: _stage ? Colors.black : null,
        foregroundColor: _stage ? Colors.white : null,
        title: Text('№ ${song.summary.labelNumber}'),
        actions: [
          IconButton(
            tooltip: 'Избранное',
            onPressed: _toggleFavorite,
            icon: Icon(
              song.summary.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: song.summary.isFavorite
                  ? (_stage ? Colors.white : theme.colorScheme.primary)
                  : null,
            ),
          ),
          IconButton(
            tooltip: 'Добавить в подборку',
            onPressed: () => _openSetlists(song),
            icon: const Icon(Icons.playlist_add),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'chords':
                  setState(() => _showChords = !_showChords);
                case 'stage':
                  setState(() => _stage = !_stage);
                case 'bigger':
                  setState(() => _scale = (_scale + 0.1).clamp(0.9, 1.8));
                case 'smaller':
                  setState(() => _scale = (_scale - 0.1).clamp(0.9, 1.8));
                case 'reset':
                  setState(() => _scale = 1.0);
                case 'sheet':
                  await _openSheet(song);
                case 'pdf':
                  try {
                    await SheetExporter.share(song, key: displayedKey);
                  } catch (error) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Не удалось собрать PDF: $error')),
                    );
                  }
              }
            },
            itemBuilder: (context) => [
              if (song.chords.isNotEmpty)
                PopupMenuItem(
                    value: 'chords',
                    child: Text(
                        _showChords ? 'Скрыть аккорды' : 'Показать аккорды')),
              if (song.sheetAsset != null)
                const PopupMenuItem(
                    value: 'sheet', child: Text('Открыть ноты')),
              PopupMenuItem(
                  value: 'stage',
                  child:
                      Text(_stage ? 'Выйти из режима сцены' : 'Режим сцены')),
              const PopupMenuItem(value: 'pdf', child: Text('Поделиться PDF')),
              const PopupMenuItem(
                  value: 'bigger', child: Text('Крупнее текст')),
              const PopupMenuItem(
                  value: 'smaller', child: Text('Мельче текст')),
              const PopupMenuItem(
                  value: 'reset', child: Text('Сбросить размер')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          if (song.summary.bookTitle != null) ...[
            Text(
              song.summary.bookTitle!,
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
          const SizedBox(height: 8),
          Text(
            song.summary.tags.join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          if (song.credit != null && song.credit!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              song.credit!,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
          if (song.chords.isNotEmpty || song.sheetAsset != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (song.chords.isNotEmpty) ...[
                  _KeyPicker(
                    value: displayedKey,
                    originalKey: song.key,
                    onChanged: (key) => setState(() => _targetKey = key),
                    stage: _stage,
                  ),
                  Chip(label: Text('${song.summary.tempo} bpm')),
                  if (_targetKey != null && _targetKey != song.key)
                    ActionChip(
                      avatar: const Icon(Icons.undo, size: 16),
                      label: Text('вернуть ${song.key}'),
                      onPressed: () => setState(() => _targetKey = null),
                    ),
                ],
                if (song.sheetAsset != null)
                  ActionChip(
                    avatar: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: const Text('Ноты'),
                    onPressed: () => _openSheet(song),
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
                  .map((chord) => Chip(
                        label: Text(chord,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        backgroundColor: _stage
                            ? Colors.white24
                            : theme.colorScheme.secondaryContainer,
                        labelStyle: TextStyle(
                            color: _stage
                                ? Colors.white
                                : theme.colorScheme.onSecondaryContainer),
                      ))
                  .toList(),
            ),
          ],
          if (song.audioAsset != null) ...[
            const SizedBox(height: 16),
            AudioBar(asset: song.audioAsset!, stage: _stage),
          ],
          const SizedBox(height: 24),
          ...song.stanzas.map((stanza) => _StanzaBlock(
                stanza: stanza,
                scale: _scale,
                stage: _stage,
                color: onSurface,
              )),
        ],
      ),
    );
  }
}

class _KeyPicker extends StatelessWidget {
  const _KeyPicker({
    required this.value,
    required this.originalKey,
    required this.onChanged,
    required this.stage,
  });

  final String value;
  final String originalKey;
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
                  child: Text('Тональность: $key',
                      style: TextStyle(color: stage ? Colors.white : null)),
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
  });

  final Stanza stanza;
  final double scale;
  final bool stage;
  final Color color;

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
          .map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(line,
                    style: stanza.isRefrain
                        ? textStyle?.copyWith(fontWeight: FontWeight.w600)
                        : textStyle),
              ))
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
            'ПРИПЕВ',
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

class _AddToSetlistSheet extends ConsumerWidget {
  const _AddToSetlistSheet({required this.songNumber, required this.title});

  final int songNumber;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setlistsAsync = ref.watch(setlistsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Добавить «$title»',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            setlistsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Text('Ошибка: $error'),
              data: (setlists) => Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ...setlists.map(
                      (setlist) => ListTile(
                        leading: const Icon(Icons.queue_music),
                        title: Text(setlist.title),
                        subtitle: Text('${setlist.count} песен'),
                        onTap: () async {
                          final added = await ref
                              .read(setlistRepositoryProvider)
                              .addSong(setlist.id, songNumber);
                          ref.invalidate(setlistItemsProvider(setlist.id));
                          ref.invalidate(setlistsProvider);
                          if (context.mounted) Navigator.of(context).pop(added);
                        },
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.add),
                      title: const Text('Новая подборка'),
                      onTap: () async {
                        final name = await _askTitle(context);
                        if (name == null || name.trim().isEmpty) return;
                        final repo = ref.read(setlistRepositoryProvider);
                        final id = await repo.create(name.trim());
                        final added = await repo.addSong(id, songNumber);
                        ref.invalidate(setlistItemsProvider(id));
                        ref.invalidate(setlistsProvider);
                        if (context.mounted) Navigator.of(context).pop(added);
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
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Название подборки'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration:
            const InputDecoration(hintText: 'Например: Воскресное служение'),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена')),
        FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Создать')),
      ],
    ),
  );
}
