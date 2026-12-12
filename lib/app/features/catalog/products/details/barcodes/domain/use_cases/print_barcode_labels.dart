import 'package:accounting_software/app/core/platform/print/print.dart';

import '../labels/barcode_label.dart';
import '../labels/barcode_label_document.dart';
import '../labels/barcode_label_limits.dart';

final class PrintLabelsOutcome {
  const PrintLabelsOutcome({required this.result, required this.skipped});

  final PrintResult result;
  final List<BarcodeLabel> skipped;
}

final class PrintBarcodeLabels {
  const PrintBarcodeLabels(this._printService);

  final PrintService _printService;

  Future<PrintLabelsOutcome> call({
    required List<BarcodeLabel> labels,
    required int copies,
    String? productName,
  }) async {
    if (copies < 1 || copies > BarcodeLabelLimits.maxCopiesPerLabel ||
        labels.length * copies > BarcodeLabelLimits.maxTotalLabels) {
      return const PrintLabelsOutcome(
        result: PrintUnsupported('Requested label count is outside the allowed limits.'),
        skipped: [],
      );
    }
    final valid = <BarcodeLabel>[];
    final skipped = <BarcodeLabel>[];
    final document = BarcodeLabelDocument(
      labels: labels,
      productName: productName,
    );
    final payload = document.render(PrintFormat.html) as HtmlPrintPayload;
    // Keep the mapper's validity decision aligned with the document renderer.
    for (final label in labels) {
      if (_isValid(label)) {
        valid.add(label);
      } else {
        skipped.add(label);
      }
    }
    if (valid.isEmpty) {
      return PrintLabelsOutcome(
        result: const PrintUnsupported('No selected barcode can be encoded.'),
        skipped: List.unmodifiable(skipped),
      );
    }
    final filteredDocument = BarcodeLabelDocument(
      labels: valid,
      productName: productName,
    );
    final result = await _printService.print(
      PrintJob(document: filteredDocument, copies: copies),
    );
    return PrintLabelsOutcome(
      result: result,
      skipped: List.unmodifiable(skipped),
    );
  }

  bool _isValid(BarcodeLabel label) {
    final doc = BarcodeLabelDocument(labels: [label]);
    final payload = doc.render(PrintFormat.html) as HtmlPrintPayload;
    return !payload.html.contains('<body></body>');
  }
}
