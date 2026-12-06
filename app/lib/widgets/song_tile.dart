import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/song.dart';

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    this.showScore = false,
    this.showBook = false,
  });

  final SongSummary song;
  final bool showScore;
  final bool showBook;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: () => context.push('/song/${song.number}'),
      leading: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          song.labelNumber,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSecondaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium,
      ),
      subtitle: Text(
        [
          if (showBook && song.bookTitle != null) song.bookTitle!,
          if (song.tags.isNotEmpty) song.tags.take(2).join(' · '),
          '${song.key} · ${song.tempo} bpm',
        ].join('  ·  '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: song.isFavorite
          ? Icon(Icons.favorite, size: 20, color: theme.colorScheme.primary)
          : (showScore && song.score != null
              ? Text(
                  song.score!.toStringAsFixed(2),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                )
              : null),
    );
  }
}
