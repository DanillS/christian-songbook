import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:printing/printing.dart';

/// Shows a bundled score PDF with zoom, print and share actions.
///
/// The PDF is shipped inside the APK, so the screen works fully offline.
class SheetViewerScreen extends StatefulWidget {
  const SheetViewerScreen({
    super.key,
    required this.asset,
    required this.title,
  });

  final String asset;
  final String title;

  @override
  State<SheetViewerScreen> createState() => _SheetViewerScreenState();
}

class _SheetViewerScreenState extends State<SheetViewerScreen> {
  late Future<Uint8List> _future = _load();
  Uint8List? _bytes;

  Future<Uint8List> _load() async {
    final data = await rootBundle.load(widget.asset);
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    _bytes = bytes;
    return bytes;
  }

  Future<Uint8List> _layoutPdf(PdfPageFormat format) async => _bytes!;

  void _retry() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Ноты · ${widget.title}')),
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
                    const Text('Не удалось открыть ноты'),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _retry, child: const Text('Повторить')),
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
