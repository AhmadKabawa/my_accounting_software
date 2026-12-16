import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_limits.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/use_cases/print_barcode_labels.dart';

class _Transport implements PrintTransport {
  _Transport(this.result);
  final PrintResult result;
  int sends = 0;
  @override
  PrinterTransportKind get kind => PrinterTransportKind.browser;
  @override
  bool get isAvailable => true;
  @override
  Future<PrintResult> send(PrintPayload payload) async {
    sends++;
    return result;
  }
}

class _SerialUnavailable implements PrintTransport {
  const _SerialUnavailable();
  @override
  PrinterTransportKind get kind => PrinterTransportKind.serial;
  @override
  bool get isAvailable => false;
  @override
  Future<PrintResult> send(PrintPayload payload) async => const PrintDispatched();
}

void main() {
  const validLabel = BarcodeLabel(
    barcode: '4006381333931',
    barcodeType: 'EAN13',
    sku: 'SKU-01',
  );

  PrintBarcodeLabels useCase(_Transport transport) => PrintBarcodeLabels(
    PrintLabelsUseCase(
      encoders: const [HtmlLabelEncoder()],
      transports: [transport],
    ),
    const PrinterProfileResolver(serialTransport: _SerialUnavailable()),
  );

  test('converts labels to shared LabelSpec and dispatches once', () async {
    final transport = _Transport(const PrintDispatched());
    final outcome = await useCase(transport)(
      labels: const [
        BarcodeLabel(barcode: '4006381333931', barcodeType: 'EAN13', sku: 'SKU-A'),
        BarcodeLabel(barcode: '5901234123457', barcodeType: 'EAN13', sku: 'SKU-B'),
      ],
      copies: 2,
      media: BarcodeLabelMedia.label,
    );

    expect(outcome.status, PrintLabelsStatus.dispatched);
    expect(outcome.skipped, isEmpty);
    expect(transport.sends, 1);
  });

  test('invalid and unsupported barcodes are skipped before dispatch', () async {
    final transport = _Transport(const PrintDispatched());
    final outcome = await useCase(transport)(
      labels: const [
        BarcodeLabel(barcode: 'invalid', barcodeType: 'EAN13', sku: 'SKU-02'),
        BarcodeLabel(barcode: '123', barcodeType: 'NOT-A-TYPE', sku: 'SKU-03'),
      ],
      copies: 1,
      media: BarcodeLabelMedia.label,
    );

    expect(outcome.status, PrintLabelsStatus.nothingPrintable);
    expect(outcome.skipped, hasLength(2));
    expect(transport.sends, 0);
  });

  test('maps transport failures to failed outcomes', () async {
    final transport = _Transport(PrintFailed(StateError('failed')));
    final outcome = await useCase(transport)(
      labels: const [validLabel],
      copies: 1,
      media: BarcodeLabelMedia.label,
    );

    expect(outcome.status, PrintLabelsStatus.failed);
    expect(outcome.result, isA<PrintFailed>());
  });

  test('rejects copy and total label limits before dispatch', () async {
    final transport = _Transport(const PrintDispatched());
    final print = useCase(transport);
    final tooManyCopies = await print(
      labels: const [validLabel],
      copies: BarcodeLabelLimits.maxCopiesPerLabel + 1,
      media: BarcodeLabelMedia.label,
    );
    final tooManyLabels = await print(
      labels: List.filled(BarcodeLabelLimits.maxTotalLabels, validLabel),
      copies: 2,
      media: BarcodeLabelMedia.label,
    );

    expect(tooManyCopies.status, PrintLabelsStatus.outOfLimits);
    expect(tooManyLabels.status, PrintLabelsStatus.outOfLimits);
    expect(transport.sends, 0);
  });

  test('routes continuous roll to the resolved printer profile', () async {
    final transport = _Transport(const PrintDispatched());
    final outcome = await useCase(transport)(
      labels: const [validLabel],
      copies: 1,
      media: BarcodeLabelMedia.roll,
    );

    expect(outcome.status, PrintLabelsStatus.dispatched);
  });
}
