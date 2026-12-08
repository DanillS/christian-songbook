import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/models/song.dart';
import '../../core/search/transpose.dart';

/// Localized captions embedded into the exported PDF.
class SheetLabels {
  const SheetLabels({
    required this.key,
    required this.chords,
    required this.refrain,
    required this.collection,
    required this.offline,
  });

  final String key;
  final String chords;
  final String refrain;
  final String collection;
  final String offline;
}

/// Builds an A4 chord sheet (lyrics + chords) and opens the system share sheet.
class SheetExporter {
  static const String _fontAsset = 'assets/fonts/NotoSans-Regular.ttf';

  static Future<void> share(
    SongDetail song, {
    String? key,
    SheetLabels? labels,
  }) async {
    final bytes = await build(song, key: key, labels: labels);
    await Printing.sharePdf(bytes: bytes, filename: fileName(song));
  }

  /// Printed header for the exported sheet.  Uses the collection label
  /// (`PV-693` -> `693`) rather than the internal database id.
  static String headerTitle(SongDetail song) =>
      '№ ${song.summary.labelNumber} · ${song.title}';

  /// Shared file name.  Also uses the printed collection number so the file
  /// matches the sheet even when the internal id differs.
  static String fileName(SongDetail song) =>
      'song-${song.summary.labelNumber}.pdf';

  /// Renders the PDF in memory (kept separate from sharing so it is testable).
  ///
  /// [key] lets the printed sheet follow the key the user transposed to.
  static Future<Uint8List> build(
    SongDetail song, {
    String? key,
    SheetLabels? labels,
  }) async {
    final caption = labels ??
        const SheetLabels(
          key: 'Тональность',
          chords: 'Аккорды',
          refrain: 'ПРИПЕВ',
          collection: 'Сборник',
          offline: 'офлайн-версия',
        );
    final displayKey = key ?? song.key;
    final chords = displayKey == song.key
        ? song.chords
        : transposeProgression(song.chords,
            fromKey: song.key, toKey: displayKey);
    final font = pw.Font.ttf(await rootBundle.load(_fontAsset));
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: font, italic: font),
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 8),
            decoration: const pw.BoxDecoration(
              border:
                  pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  headerTitle(song),
                  style: pw.TextStyle(
                      fontSize: 20, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  '${caption.key} $displayKey · ${song.summary.tempo} bpm · ${song.meter}',
                  style: const pw.TextStyle(
                      fontSize: 11, color: PdfColors.grey800),
                ),
                if (song.summary.tags.isNotEmpty)
                  pw.Text(
                    song.summary.tags.join(' · '),
                    style: const pw.TextStyle(
                        fontSize: 10, color: PdfColors.grey600),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          if (chords.isNotEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                '${caption.chords}: ${chords.join('  –  ')}',
                style: pw.TextStyle(
                    fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ),
          pw.SizedBox(height: 16),
          ...song.stanzas.map(
            (stanza) => pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 14),
              padding: stanza.isRefrain
                  ? const pw.EdgeInsets.all(10)
                  : pw.EdgeInsets.zero,
              decoration: stanza.isRefrain
                  ? pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: pw.BorderRadius.circular(4),
                    )
                  : null,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (stanza.isRefrain)
                    pw.Text(
                      caption.refrain,
                      style: const pw.TextStyle(
                        fontSize: 9,
                        letterSpacing: 1.2,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ...stanza.lines.map(
                    (line) => pw.Text(
                      line,
                      style: pw.TextStyle(
                        fontSize: 13,
                        lineSpacing: 3,
                        fontWeight:
                            stanza.isRefrain ? pw.FontWeight.bold : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            '${song.summary.bookTitle ?? caption.collection} · ${caption.offline} · '
            '${DateTime.now().toIso8601String().substring(0, 10)}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
          ),
        ],
      ),
    );

    return document.save();
  }
}
