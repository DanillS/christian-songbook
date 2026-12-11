import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:printing/printing.dart';

import '../../core/models/song.dart';
import '../../l10n/l10n.dart';
import 'sheet_merger.dart';

/// Shows one or more score PDFs as a single continuous document.
///
/// Every source works offline: the 800 sheets bundled in the APK, files
/// extracted from a downloaded pack, and sheets imported from a link.
class SheetViewerScreen extends StatefulWidget {
  const SheetViewerScreen({
    super.key,
    required this.title,
    required this.notes,
  });

  final String title;
  final List<SheetNote> notes;

  @override
  State<SheetViewerScreen> createState() => _SheetViewerScreenState();
}

class _SheetViewerScreenState extends State<SheetViewerScreen> {
  late Future<Uint8List> _future = _load();
  Uint8List? _bytes;

  Future<Uint8List> _load() async {
    final bytes = await SheetMerger.load(widget.notes);
    _bytes = bytes;
    return bytes;
  }

  Future<Uint8List> _layoutPdf(PdfPageFormat format) async => _bytes!;

  void _retry() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text('${l10n.notesChip} · ${widget.title}')),
      body: FutureBuilder<Uint8List>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.picture_as_pdf_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(l10n.sheetOpenError),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _retry,
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return PdfPreview(
            build: _layoutPdf,
            pdfFileName: '${widget.title}.pdf',
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            loadingWidget: const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}
