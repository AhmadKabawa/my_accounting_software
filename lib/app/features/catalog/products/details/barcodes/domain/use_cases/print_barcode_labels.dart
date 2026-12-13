import 'package:accounting_software/app/core/platform/print/print.dart';

import '../labels/barcode_label.dart';
import '../labels/barcode_label_document.dart';
import '../labels/barcode_label_limits.dart';

enum PrintLabelsStatus {
  dispatched,
  unsupported,
  failed,
  outOfLimits,
  nothingPrintable,
}

final class PrintLabelsOutcome {
  const PrintLabelsOutcome({
    required this.status,
    required this.result,
    required this.skipped,
  });

  final PrintLabelsStatus status;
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
        status: PrintLabelsStatus.outOfLimits,
        result: PrintUnsupported(
          'Requested label count is outside the allowed limits.',
        ),
        skipped: [],
      );
    }
    var skipped = const <BarcodeLabel>[];
    try {
      final document = BarcodeLabelDocument(
        labels: labels,
        productName: productName,
        copiesPerLabel: copies,
      );
      skipped = document.skippedLabels;
      if (document.printableLabels.isEmpty) {
        return PrintLabelsOutcome(
          status: PrintLabelsStatus.nothingPrintable,
          result: const PrintUnsupported(
            'No selected barcode can be encoded.',
          ),
          skipped: List.unmodifiable(skipped),
        );
      }
      final result = await _printService.print(
        PrintJob(document: document, copies: 1),
      );
      final status = switch (result) {
        PrintDispatched() => PrintLabelsStatus.dispatched,
        PrintUnsupported() => PrintLabelsStatus.unsupported,
        PrintFailed() => PrintLabelsStatus.failed,
      };
      return PrintLabelsOutcome(
        status: status,
        result: result,
        skipped: List.unmodifiable(skipped),
      );
    } catch (error) {
      return PrintLabelsOutcome(
        status: PrintLabelsStatus.failed,
        result: PrintFailed(error),
        skipped: List.unmodifiable(skipped),
      );
    }
  }
}
