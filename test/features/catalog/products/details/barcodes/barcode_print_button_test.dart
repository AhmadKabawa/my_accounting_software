import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/use_cases/print_barcode_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_print_button.dart';
import '../../../../../support/fakes/fake_print_service.dart';
import '../../../../../helpers/localized_app.dart';

class _Repository implements ProductBarcodesRepository {
  _Repository(this.data);

  final ProductBarcodesData data;

  @override
  Future<Either<Failure, ProductBarcodesData>> load(int productId) async =>
      Right(data);

  @override
  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode) async =>
      const Right(null);

  @override
  Future<Either<Failure, Map<String, BarcodeOwner>>> findOwners(
    List<String> barcodes,
  ) async => const Right({});
}

class _AvailableBrowserTransport implements PrintTransport {
  @override
  PrinterTransportKind get kind => PrinterTransportKind.browser;
  @override
  bool get isAvailable => true;
  @override
  Future<PrintResult> send(PrintPayload payload) async => const PrintDispatched();
}

class _UnavailableSerialTransport implements PrintTransport {
  @override
  PrinterTransportKind get kind => PrinterTransportKind.serial;
  @override
  bool get isAvailable => false;
  @override
  Future<PrintResult> send(PrintPayload payload) async => const PrintDispatched();
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  Future<ProductBarcodesSection> section({
    required List<ProductBarcodeVariant> variants,
    List<ProductBarcodeEntry> entries = const [],
  }) async {
    final value = ProductBarcodesSection(
      productId: 1,
      repository: _Repository(
        ProductBarcodesData(variants: variants, entries: entries),
      ),
    );
    await value.load();
    return value;
  }

  Future<void> registerService({Set<PrintFormat> formats = const {PrintFormat.html}}) async {
    await sl.reset();
    final service = FakePrintService(formats: formats);
    sl.registerSingleton<PrintService>(service);
    final core = PrintLabelsUseCase(
      encoders: const [HtmlLabelEncoder()],
      transports: [_AvailableBrowserTransport()],
    );
    final resolver = PrinterProfileResolver(
      serialTransport: _UnavailableSerialTransport(),
    );
    sl.registerSingleton<PrintBarcodeLabels>(
      PrintBarcodeLabels(core, resolver),
    );
  }

  tearDown(() async => sl.reset());

  testWidgets('enables printing when a saved active primary barcode exists', (
    tester,
  ) async {
    await registerService();
    final value = await section(
      variants: const [ProductBarcodeVariant(id: 1, sku: 'SKU-1')],
      entries: const [
        ProductBarcodeEntry(
          id: 8,
          variantId: 1,
          barcode: '4006381333931',
          barcodeType: 'EAN13',
          source: 'factory',
          isPrimary: true,
          isActive: true,
        ),
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BarcodePrintButton(
            section: value,
            hasUnsavedVariants: false,
          ),
        ),
      ),
    );

    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNotNull);
  });

  testWidgets('disables and explains when print capability is absent', (
    tester,
  ) async {
    await registerService(formats: const {});
    final value = await section(
      variants: const [ProductBarcodeVariant(id: 1, sku: 'SKU-1')],
    );

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BarcodePrintButton(
            section: value,
            hasUnsavedVariants: false,
          ),
        ),
      ),
    );

    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
    expect(
      find.text('Printing is not supported on this platform.'),
      findsOneWidget,
    );
  });

  testWidgets('disables and shows save-first guidance for dirty sections', (
    tester,
  ) async {
    await registerService();
    final value = await section(
      variants: const [ProductBarcodeVariant(id: 1, sku: 'SKU-1')],
    );
    value.markInvalidMatrixDraft(true);

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BarcodePrintButton(
            section: value,
            hasUnsavedVariants: false,
          ),
        ),
      ),
    );

    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
    expect(
      find.text('Save changes before printing.'),
      findsOneWidget,
    );
  });

  testWidgets('disables when no variant has an eligible saved primary', (
    tester,
  ) async {
    await registerService();
    final value = await section(
      variants: const [ProductBarcodeVariant(id: 1, sku: 'SKU-1')],
    );

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BarcodePrintButton(
            section: value,
            hasUnsavedVariants: false,
          ),
        ),
      ),
    );

    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
    expect(
      find.text(
        'No variants have a saved primary barcode eligible for printing.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('disables when variants are dirty even if barcode section is clean', (
    tester,
  ) async {
    await registerService();
    final value = await section(
      variants: const [
        ProductBarcodeVariant(id: 1, sku: 'SKU-1'),
      ],
      entries: const [
        ProductBarcodeEntry(
          id: 8,
          variantId: 1,
          barcode: '4006381333931',
          barcodeType: 'EAN13',
          source: 'factory',
          isPrimary: true,
          isActive: true,
        ),
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BarcodePrintButton(
            section: value,
            hasUnsavedVariants: true,
          ),
        ),
      ),
    );

    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
  });
}
