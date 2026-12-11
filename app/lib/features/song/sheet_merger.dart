import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/models/song.dart';

/// Loads one or more score PDFs and turns them into a single continuous PDF.
///
/// A song can have several arrangements (vocal, guitar, orchestra, …), and a
/// single arrangement can have several pages.  The viewer should scroll through
/// all of them as one document instead of asking the user to switch files.
class SheetMerger {
  static const int _dpi = 150;

  static Future<Uint8List> load(List<SheetNote> notes) async {
    final sources = <Uint8List>[];
    for (final note in notes) {
      sources.add(await _read(note));
    }
    if (sources.isEmpty) throw StateError('no sheets');
    if (sources.length == 1) return sources.first;

    final digest = sha256.convert(sources.expand((bytes) => bytes).toList());
    final dir = await getTemporaryDirectory();
    final cache = File(p.join(dir.path, 'sheets_v3_$digest.pdf'));
    if (await cache.exists()) {
      try {
        return await cache.readAsBytes();
      } on Object {
        // Corrupt cache entry: rebuild it below.
      }
    }

    final document = pw.Document();
    for (final bytes in sources) {
      await for (final page in Printing.raster(bytes, dpi: _dpi.toDouble())) {
        final format = PdfPageFormat(
          page.width * 72 / _dpi,
          page.height * 72 / _dpi,
          marginAll: 0,
        );
        // Encode to PNG instead of raw RGBA: a 20-page score would otherwise
        // keep ~170 MB of pixels in memory until save().
        final png = await page.toPng();
        document.addPage(
          pw.Page(
            pageFormat: format,
            build: (_) => pw.FullPage(
              ignoreMargins: true,
              child: pw.Image(
                pw.MemoryImage(png),
                fit: pw.BoxFit.contain,
              ),
            ),
          ),
        );
      }
    }

    final merged = await document.save();
    try {
      await cache.writeAsBytes(merged, flush: true);
    } on Object {
      // The merged document is still usable for this session.
    }
    return merged;
  }

  static Future<Uint8List> _read(SheetNote note) async {
    if (note.asset != null) {
      final data = await rootBundle.load(note.asset!);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    if (note.filePath != null) {
      return File(note.filePath!).readAsBytes();
    }
    throw StateError('sheet has no source');
  }
}
