import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/book_titles.dart';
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

  String? _bookTitle(String locale) {
    final raw = song.bookTitle;
    if (raw == null) return null;
    final prefix = song.idx.split('-').first;
    return localizedBookTitle(prefix, raw, locale);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final bookTitle = _bookTitle(locale);
    final subtitle = [
      if (showBook && bookTitle != null) bookTitle,
      if (song.tags.isNotEmpty)
        song.tags.take(2).map((tag) => localizedTag(tag, locale)).join(' · '),
    ];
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
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle.join('  ·  '),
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
