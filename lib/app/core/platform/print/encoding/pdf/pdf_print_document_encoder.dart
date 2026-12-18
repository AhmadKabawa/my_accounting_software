import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../render/print_template_renderer.dart';

/// Encodes the shared raster pages as exact-size, edge-to-edge PDF pages.
final class PdfPrintDocumentEncoder {
  Future<Uint8List> encode(RenderedPrintDocument document) async {
    if (document.pages.isEmpty) {
      throw ArgumentError('A print document must contain at least one page.');
    }

    final pdf = pw.Document();
    for (final page in document.pages) {
      final image = pw.MemoryImage(await page.toPng());
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(
            document.template.widthMm * PdfPageFormat.mm,
            (document.template.resolvedHeightMm ??
                    document.template.heightMm ??
                    0) *
                PdfPageFormat.mm,
            marginAll: 0,
          ),
          build: (_) => pw.Image(
            image,
            fit: pw.BoxFit.fill,
          ),
        ),
      );
    }
    return pdf.save();
  }
}
