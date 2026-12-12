import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/use_cases/print_barcode_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_limits.dart';
import 'package:accounting_software/test/support/fakes/fake_print_service.dart';

void main() {
  const validLabel = BarcodeLabel(
    barcode: '4006381333931',
    barcodeType: 'EAN13',
    sku: 'SKU-01',
  );

  test('sends a document and preserves the requested copies', () async {
    final service = FakePrintService();
    final outcome = await PrintBarcodeLabels(service)(
      labels: const [validLabel],
      copies: 3,
    );

    expect(outcome.result, isA<PrintDispatched>());
    expect(outcome.skipped, isEmpty);
    expect(service.jobs, hasLength(1));
    expect(service.jobs.single.copies, 3);
    expect(service.jobs.single.document, isA<PrintableDocument>());
  });

  test('returns Unsupported and skipped entries when all barcodes are invalid', () async {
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
    expect(outcome.skipped, hasLength(1));
    expect(service.jobs, isEmpty);
  });

  test('preserves service failures', () async {
    final service = FakePrintService(result: PrintFailed(StateError('failed')));
    final outcome = await PrintBarcodeLabels(service)(
      labels: const [validLabel],
      copies: 1,
    );

    expect(outcome.result, isA<PrintFailed>());
    expect(service.jobs, hasLength(1));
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
    expect(service.jobs, isEmpty);
  });
}
