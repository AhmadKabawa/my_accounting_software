import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

void main() {
  test('barcode symbology parses legacy names without case sensitivity', () {
    expect(BarcodeSymbology.tryParse('EAN13'), BarcodeSymbology.ean13);
    expect(BarcodeSymbology.tryParse('upc'), BarcodeSymbology.upcA);
    expect(BarcodeSymbology.tryParse('UPCA'), BarcodeSymbology.upcA);
    expect(BarcodeSymbology.tryParse('Code128'), BarcodeSymbology.code128);
    expect(BarcodeSymbology.tryParse('unknown'), isNull);
  });

  test('barcode validation and SVG generation share one implementation', () {
    expect(BarcodeSymbology.ean13.isValid('5901234123457'), isTrue);
    expect(BarcodeSymbology.ean13.toSvg('bad'), isNull);
    expect(BarcodeSymbology.ean13.toSvg('5901234123457'), contains('<svg'));
  });

  test('label collections are immutable and validate batch limits', () {
    final elements = <LabelElement>[const LabelText(text: 'Item')];
    final label = LabelSpec(elements: elements);
    elements.clear();
    expect(label.elements, hasLength(1));
    expect(label, LabelSpec(elements: const [LabelText(text: 'Item')]));

    final labels = <LabelSpec>[label];
    final batch = LabelBatch(labels: labels, copies: 2);
    labels.clear();
    expect(batch.total, 2);
    expect(
      batch,
      LabelBatch(
        labels: [
          LabelSpec(elements: const [LabelText(text: 'Item')]),
        ],
        copies: 2,
      ),
    );
    expect(batch.expanded, hasLength(2));

    final second = LabelSpec(elements: const [LabelText(text: 'Second')]);
    final repeated = LabelBatch(labels: [label, second], copies: 2);
    expect(repeated.expanded, [label, second, label, second]);
    expect(batch.validate(), LabelBatchIssue.none);
    expect(
      LabelBatch(labels: [label], copies: 0).validate(),
      LabelBatchIssue.invalidCopies,
    );
    expect(LabelBatch(labels: []).validate(), LabelBatchIssue.empty);
    expect(
      LabelBatch(labels: List.filled(11, label), copies: 50).validate(),
      LabelBatchIssue.overTotal,
    );
  });

  test('media presets distinguish gap, continuous and sheet media', () {
    expect(MediaPresets.label50x30.kind, MediaKind.gap);
    expect(
      MediaPresets.label50x30,
      MediaSpec(kind: MediaKind.gap, widthMm: 50, heightMm: 30),
    );
    expect(MediaPresets.rollCard50x30.kind, MediaKind.continuous);
    expect(MediaPresets.a4Sheet.columns, 2);
    expect(
      PrinterProfiles.escPos480(MediaPresets.rollCard50x30).printableWidthDots,
      480,
    );
  });
}
