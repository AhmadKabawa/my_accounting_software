import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_scan_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_scan_bar.dart';
import '../../../../../../../core/platform/scan/fake_scan_service.dart';
import '../../../../../../../helpers/localized_app.dart';

class _Repository implements ProductBarcodesRepository {
  BarcodeOwner? owner;
  Completer<Either<Failure, BarcodeOwner?>>? completer;

  @override
  Future<Either<Failure, ProductBarcodesData>> load(int productId) async =>
      const Right(ProductBarcodesData(variants: [], entries: []));

  @override
  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode) async =>
      completer?.future ?? Right(owner);

  @override
  Future<Either<Failure, Map<String, BarcodeOwner>>> findOwners(
    List<String> barcodes,
  ) async {
    final Either<Failure, BarcodeOwner?> result = completer == null
        ? Right(owner)
        : await completer!.future;
    return result.fold(
      (failure) => Left(failure),
      (value) => Right({
        if (value != null)
          for (final barcode in barcodes) barcode: value,
      }),
    );
  }
}

ScanEvent _event(String value) => ScanEvent(
  raw: value,
  value: value,
  source: ScanSourceKind.keyboardWedge,
  at: DateTime.utc(2026),
);

Future<void> _pumpBar(WidgetTester tester, BarcodeScanCubit cubit) async {
  await tester.pumpWidget(
    buildTestApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BarcodeScanBar(
            cubit: cubit,
            scanService: FakeScanService(),
            readOnly: false,
            productId: 7,
            onFoundHere: (_) {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'a scan in the search bar sets the query and highlights its variant',
    (tester) async {
      final repository = _Repository();
      final section =
          ProductBarcodesSection(productId: 7, repository: repository)
            ..variants = const [ProductBarcodeVariant(id: 1, sku: 'SKU-LOCAL')]
            ..entries = const [
              ProductBarcodeEntry(
                id: 3,
                variantId: 1,
                barcode: 'CODE128-A',
                barcodeType: 'CODE128',
                source: 'factory',
                isPrimary: true,
                isActive: true,
              ),
            ];
      final view = SalesUnitsViewController()..setColorFilter('id:9');
      final cubit = BarcodeScanCubit(
        section: section,
        repository: repository,
        canManage: true,
      );
      final search = TextEditingController();
      addTearDown(search.dispose);
      addTearDown(view.dispose);
      addTearDown(cubit.close);
      addTearDown(section.dispose);
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: FilterBar(
              searchHintKey: CatalogUiKeys.search,
              searchController: search,
              onSearchChanged: view.setSearch,
              activeFilters: const [],
              onClearAll: view.clearFilters,
              searchPanel: BarcodeScanBar(
                cubit: cubit,
                scanService: FakeScanService(),
                readOnly: true,
                productId: 7,
                searchOnly: true,
                onFoundHere: (barcode) => search.text = barcode,
                onFoundVariant: (outcome) => view.showScannedBarcode(
                  outcome.barcode,
                  'id:${outcome.variantId}',
                ),
              ),
            ),
          ),
        ),
      );
      await cubit.submit(_event('CODE128-A'));
      await tester.pumpAndSettle();
      expect(search.text, 'CODE128-A');
      expect(view.state.query.search, 'CODE128-A');
      expect(view.state.query.colorKey, isNull);
      expect(view.scannedRow, 'id:1');
      expect(find.byType(AppChipSelect<BarcodeScanMode>), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows the local variant SKU in the scan result', (tester) async {
    final repository = _Repository();
    final section = ProductBarcodesSection(productId: 7, repository: repository)
      ..variants = const [ProductBarcodeVariant(id: 1, sku: 'SKU-LOCAL')]
      ..entries = const [
        ProductBarcodeEntry(
          id: 3,
          variantId: 1,
          barcode: 'CODE128-A',
          barcodeType: 'CODE128',
          source: 'factory',
          isPrimary: true,
          isActive: true,
        ),
      ];
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    await _pumpBar(tester, cubit);

    await cubit.submit(_event('CODE128-A'));
    await tester.pumpAndSettle();

    expect(
      find.text('Barcode for variant SKU-LOCAL belongs to this product.'),
      findsOneWidget,
    );
    await cubit.close();
    section.dispose();
  });

  testWidgets('shows the remote owner SKU in the scan result', (tester) async {
    final repository = _Repository()
      ..owner = const BarcodeOwner(
        barcodeId: 9,
        variantId: 4,
        productId: 22,
        sku: 'SKU-REMOTE',
        isActive: true,
      );
    final section = ProductBarcodesSection(
      productId: 7,
      repository: repository,
    );
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    await _pumpBar(tester, cubit);

    await cubit.submit(_event('REMOTE'));
    await tester.pumpAndSettle();

    expect(
      find.text('Barcode for variant SKU-REMOTE belongs to another product.'),
      findsOneWidget,
    );
    await cubit.close();
    section.dispose();
  });

  testWidgets('keeps scan input enabled and disables mode chips while busy', (
    tester,
  ) async {
    final repository = _Repository()
      ..completer = Completer<Either<Failure, BarcodeOwner?>>();
    final section = ProductBarcodesSection(
      productId: 7,
      repository: repository,
    );
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    await _pumpBar(tester, cubit);

    final lookup = cubit.submit(_event('REMOTE'));
    await tester.pump();

    expect(
      tester
          .widget<AppChipSelect<BarcodeScanMode>>(
            find.byType(AppChipSelect<BarcodeScanMode>),
          )
          .enabled,
      isFalse,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);

    repository.completer!.complete(const Right(null));
    await lookup;
    await tester.pumpAndSettle();
    await cubit.close();
    section.dispose();
  });

  for (final width in [360.0, 900.0]) {
    testWidgets('scan bar lays out at width $width', (tester) async {
      setScreenSize(tester, Size(width, 900));
      final repository = _Repository();
      final section = ProductBarcodesSection(
        productId: 7,
        repository: repository,
      )..variants = const [ProductBarcodeVariant(id: 1, sku: 'SKU-1')];
      final cubit = BarcodeScanCubit(
        section: section,
        repository: repository,
        canManage: true,
      );
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: width,
                child: BarcodeScanBar(
                  cubit: cubit,
                  scanService: FakeScanService(),
                  readOnly: false,
                  productId: 7,
                  onFoundHere: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      await cubit.close();
      section.dispose();
    });
  }
}
