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
    if (copies < 1 ||
        copies > BarcodeLabelLimits.maxCopiesPerLabel ||
        labels.length * copies > BarcodeLabelLimits.maxTotalLabels) {
      return const PrintLabelsOutcome(
        result: PrintUnsupported(
          'Requested label count is outside the allowed limits.',
        ),
        skipped: [],
      );
    }
    final document = BarcodeLabelDocument(
      labels: labels,
      productName: productName,
      copiesPerLabel: copies,
    );
    final skipped = document.skippedLabels;
    if (document.printableLabels.isEmpty) {
      return PrintLabelsOutcome(
        result: const PrintUnsupported('No selected barcode can be encoded.'),
        skipped: List.unmodifiable(skipped),
      );
    }
    final result = await _printService.print(
      PrintJob(document: document, copies: 1),
    );
    return PrintLabelsOutcome(
      result: result,
      skipped: List.unmodifiable(skipped),
    );
  }
}
