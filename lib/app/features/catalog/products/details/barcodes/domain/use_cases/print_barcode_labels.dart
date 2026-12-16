import 'package:accounting_software/app/core/platform/print/print.dart';

import '../labels/barcode_label.dart';
import '../labels/barcode_label_limits.dart';
import '../labels/barcode_label_spec.dart';

enum BarcodePrintStatus {
  dispatched,
  unsupported,
  failed,
  outOfLimits,
  nothingPrintable,
}

final class BarcodePrintOutcome {
  const BarcodePrintOutcome({
    required this.status,
    required this.result,
    required this.skipped,
  });

  final BarcodePrintStatus status;
  final PrintResult result;
  final List<BarcodeLabel> skipped;
}

/// Feature adapter over the shared print use case.
final class PrintBarcodeLabels {
  const PrintBarcodeLabels(this._print, this._profiles);

  final PrintLabelsUseCase _print;
  final PrinterProfileResolver _profiles;

  Future<BarcodePrintOutcome> call({
    required List<BarcodeLabel> labels,
    required int copies,
    required BarcodeLabelMedia media,
    String? productName,
  }) async {
    if (copies < 1 ||
        copies > LabelLimits.maxCopies ||
        labels.length * copies > LabelLimits.maxTotal) {
      return const BarcodePrintOutcome(
        status: BarcodePrintStatus.outOfLimits,
        result: PrintUnsupported('Requested label count is outside limits.'),
        skipped: [],
      );
    }

    final specs = <LabelSpec>[];
    final skipped = <BarcodeLabel>[];
    for (final label in labels) {
      final spec = BarcodeLabelSpec.from(label, productName: productName);
      if (spec == null) {
        skipped.add(label);
      } else {
        specs.add(spec);
      }
    }
    if (specs.isEmpty) {
      return BarcodePrintOutcome(
        status: BarcodePrintStatus.nothingPrintable,
        result: const PrintUnsupported('No selected barcode can be encoded.'),
        skipped: List.unmodifiable(skipped),
      );
    }

    final MediaSpec mediaSpec = switch (media) {
      BarcodeLabelMedia.label => MediaPresets.label50x30,
      BarcodeLabelMedia.a4 => MediaPresets.a4Sheet,
      BarcodeLabelMedia.roll => MediaPresets.rollCard50x30,
    };
    final profile = media == BarcodeLabelMedia.roll
        ? _profiles.resolve(mediaSpec)
        : PrinterProfiles.browser(mediaSpec);
    final outcome = await _print(
      batch: LabelBatch(labels: specs, copies: copies),
      profile: profile,
    );
    final status = switch (outcome) {
      PrintLabelsDispatched() => BarcodePrintStatus.dispatched,
      PrintLabelsUnsupported(_) => BarcodePrintStatus.unsupported,
      PrintLabelsFailed(_, _) => BarcodePrintStatus.failed,
      PrintLabelsInvalid(LabelBatchIssue.invalidCopies || LabelBatchIssue.overTotal) => BarcodePrintStatus.outOfLimits,
      PrintLabelsInvalid(_) => BarcodePrintStatus.nothingPrintable,
    };
    final result = switch (outcome) {
      PrintLabelsDispatched() => const PrintDispatched(),
      PrintLabelsUnsupported(final reason) => PrintUnsupported(reason.name),
      PrintLabelsFailed(final error, _) => PrintFailed(error),
      PrintLabelsInvalid(final issue) => PrintUnsupported(issue.name),
    };
    return BarcodePrintOutcome(
      status: status,
      result: result,
      skipped: List.unmodifiable(skipped),
    );
  }
}
