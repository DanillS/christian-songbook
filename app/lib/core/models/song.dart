/// Domain models for the songbook.
library;

import 'dart:convert';

class BookSummary {
  const BookSummary({
    required this.id,
    required this.title,
    required this.prefix,
    required this.language,
    required this.songCount,
  });

  final int id;
  final String title;
  final String prefix;
  final String language;
  final int songCount;
}

class SongSummary {
  const SongSummary({
    required this.number,
    required this.idx,
    required this.title,
    required this.key,
    required this.tempo,
    required this.tags,
    required this.isFavorite,
    this.score,
    this.bookId,
    this.bookTitle,
  });

  final int number;
  final String idx;
  final String title;
  final String key;
  final int tempo;
  final List<String> tags;
  final bool isFavorite;

  /// Hymn book this song belongs to (null for very old databases).
  final int? bookId;
  final String? bookTitle;

  /// Relevance score when the item comes from a search.
  final double? score;

  /// Collection number (PV-693 -> 693), falling back to the internal id.
  String get labelNumber {
    final match = RegExp(r'-(\d+)$').firstMatch(idx);
    if (match == null) return '$number';
    return int.tryParse(match.group(1)!)?.toString() ?? '$number';
  }

  SongSummary copyWith({bool? isFavorite, double? score}) => SongSummary(
        number: number,
        idx: idx,
        title: title,
        key: key,
        tempo: tempo,
        tags: tags,
        isFavorite: isFavorite ?? this.isFavorite,
        score: score ?? this.score,
        bookId: bookId,
        bookTitle: bookTitle,
      );
}

class Stanza {
  const Stanza({required this.type, required this.text});

  final String type;
  final String text;

  bool get isRefrain => type == 'refrain';

  List<String> get lines => text.split('\n');
}

class SongDetail {
  const SongDetail({
    required this.summary,
    required this.stanzas,
    required this.chords,
    required this.meter,
    required this.language,
    this.audioAsset,
    this.sheetAsset,
    this.credit,
    this.translated = false,
  });

  final SongSummary summary;
  final List<Stanza> stanzas;
  final List<String> chords;
  final String meter;
  final String language;
  final String? audioAsset;
  final String? sheetAsset;
  final String? credit;

  /// True when [stanzas] and the title come from the pre-built translation
  /// for the current interface language instead of the original text.
  final bool translated;

  int get number => summary.number;
  String get title => summary.title;
  String get key => summary.key;
}

class SetlistSummary {
  const SetlistSummary({
    required this.id,
    required this.title,
    required this.count,
    required this.isPublic,
  });

  final int id;
  final String title;
  final int count;
  final bool isPublic;
}

class SetlistItem {
  const SetlistItem({
    required this.songNumber,
    required this.title,
    required this.key,
    required this.position,
    this.bookTitle,
  });

  final int songNumber;
  final String title;
  final String key;
  final int position;
  final String? bookTitle;
}

class PerformanceRecord {
  const PerformanceRecord({
    required this.id,
    required this.performedAt,
    required this.key,
    required this.tempo,
  });

  final int id;
  final DateTime performedAt;
  final String key;
  final int tempo;
}

class SongOverride {
  const SongOverride({this.key, this.tempo});

  final String? key;
  final int? tempo;

  bool get isEmpty => key == null && tempo == null;
}

class SheetNote {
  const SheetNote({required this.title, this.asset, this.filePath});

  final String title;
  final String? asset;
  final String? filePath;

  bool get isAvailable => asset != null || filePath != null;
}

List<String> parseChords(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) return decoded.map((e) => e.toString()).toList();
  } on FormatException {
    // fall through
  }
  return raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
}
