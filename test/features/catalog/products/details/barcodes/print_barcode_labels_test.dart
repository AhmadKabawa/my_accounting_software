import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/use_cases/print_barcode_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_limits.dart';
import '../../../../../support/fakes/fake_print_service.dart';

class _ThrowingPrintService implements PrintService {
  @override
  PrintCapabilities get capabilities =>
      PrintCapabilities(formats: const {PrintFormat.html});

  @override
  Future<PrintResult> print(PrintJob job) async {
    throw StateError('unexpected print failure');
  }
}

void main() {
  const validLabel = BarcodeLabel(
    barcode: '4006381333931',
    barcodeType: 'EAN13',
    sku: 'SKU-01',
  );

  test('groups copies per label and dispatches one document copy', () async {
    final service = FakePrintService();
    final outcome = await PrintBarcodeLabels(service)(
      labels: const [
        BarcodeLabel(
          barcode: '4006381333931', barcodeType: 'EAN13', sku: 'SKU-A',
        ),
        BarcodeLabel(
          barcode: '5901234123457', barcodeType: 'EAN13', sku: 'SKU-B',
        ),
      ],
      copies: 2,
    );

    expect(outcome.result, isA<PrintDispatched>());
    expect(outcome.skipped, isEmpty);
    expect(service.jobs, hasLength(1));
    expect(service.jobs.single.copies, 1);
    expect(service.jobs.single.document, isA<PrintableDocument>());
    final html = (service.jobs.single.document.render(PrintFormat.html)
            as HtmlPrintPayload)
        .html;
    final skuPositions = [
      ...RegExp('SKU-A').allMatches(html).map((match) => match.start),
      ...RegExp('SKU-B').allMatches(html).map((match) => match.start),
    ]..sort();
    expect(
      skuPositions.map((position) => html.substring(position, position + 5)),
      ['SKU-A', 'SKU-A', 'SKU-B', 'SKU-B'],
    );
  });

  test(
    'returns Unsupported and skipped entries when all barcodes are invalid',
    () async {
      final service = FakePrintService();
      final outcome = await PrintBarcodeLabels(service)(
        labels: const [
          BarcodeLabel(
            barcode: 'invalid',
            barcodeType: 'EAN13',
            sku: 'SKU-02',
          ),
        ],
        copies: 1,
      );

      expect(outcome.result, isA<PrintUnsupported>());
      expect(outcome.status, PrintLabelsStatus.nothingPrintable);
      expect(outcome.skipped, hasLength(1));
      expect(service.jobs, isEmpty);
    },
  );

  test('preserves service failures', () async {
    final service = FakePrintService(result: PrintFailed(StateError('failed')));
    final outcome = await PrintBarcodeLabels(service)(
      labels: const [validLabel],
      copies: 1,
    );

    expect(outcome.result, isA<PrintFailed>());
    expect(outcome.status, PrintLabelsStatus.failed);
    expect(service.jobs, hasLength(1));
  });

  test('maps an unexpected service exception to a failed outcome', () async {
    final outcome = await PrintBarcodeLabels(_ThrowingPrintService())(
      labels: const [validLabel],
      copies: 1,
    );

    expect(outcome.status, PrintLabelsStatus.failed);
    expect(outcome.result, isA<PrintFailed>());
  });

  test('rejects copy and total label limits before dispatch', () async {
    final service = FakePrintService();
    final useCase = PrintBarcodeLabels(service);
    final tooManyCopies = await useCase(
      labels: const [validLabel],
      copies: BarcodeLabelLimits.maxCopiesPerLabel + 1,
    );
    final tooManyLabels = await useCase(
      labels: List.filled(
        BarcodeLabelLimits.maxTotalLabels,
        validLabel,
      ),
      copies: 2,
    );

    expect(tooManyCopies.result, isA<PrintUnsupported>());
    expect(tooManyLabels.result, isA<PrintUnsupported>());
    expect(tooManyCopies.status, PrintLabelsStatus.outOfLimits);
    expect(tooManyLabels.status, PrintLabelsStatus.outOfLimits);
    expect(service.jobs, isEmpty);
  });
}
