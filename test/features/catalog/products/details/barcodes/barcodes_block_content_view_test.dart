import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcodes_block_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  testWidgets('barcode view defaults to matrix and switches to variant cards', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(FakeCatalogApiClient()),
      ),
    );
    section.variants = const [
      ProductBarcodeVariant(
        id: 5,
        sku: 'MODEL-RED-S',
        productColorId: 11,
        colorName: 'Red',
        sizeId: 21,
        sizeName: 'S',
      ),
      ProductBarcodeVariant(
        id: 6,
        sku: 'MODEL-BLUE-M',
        productColorId: 12,
        colorName: 'Blue',
        sizeId: 22,
        sizeName: 'M',
      ),
    ];
    section.entries = const [
      ProductBarcodeEntry(
        id: 71,
        variantId: 5,
        barcode: '1234567890128',
        barcodeType: 'EAN13',
        source: 'factory',
        isPrimary: true,
        isActive: true,
      ),
    ];
    final controllers = <int, TextEditingController>{};
    TextEditingController controllerFor(int id) =>
        controllers.putIfAbsent(id, TextEditingController.new);

    await pumpScreenMatrix(
      tester,
      width: 390,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: SingleChildScrollView(
          child: BarcodesBlockContent(
            section: section,
            salesUnitsQuery: const SalesUnitsQuery(),
            readOnly: false,
            hasUnsavedVariants: false,
            errorsByVariant: const {},
            isSaving: false,
            onSave: null,
            bulkRequestedCount: null,
            barcodeTypes: const ['EAN13', 'CODE128'],
            controllerFor: controllerFor,
            barcodeTypeFor: (_) => 'EAN13',
            isManualType: (_) => false,
            onBarcodeTypeChanged: (_) => (_) {},
            onBarcodeChanged: (_) => (_) {},
            onAddFactory: (_) => () {},
            onGenerateInternal: (_) => () {},
            onGenerateInternalForEmpty: () async {},
            advancedVariantId: null,
            onAdvancedVariantChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.byType(BarcodeMatrixPanel), findsOneWidget);
    expect(find.byType(BarcodeVariantCard), findsNothing);

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();

    expect(find.byType(BarcodeMatrixPanel), findsNothing);
    expect(find.byType(BarcodeVariantCard), findsNWidgets(2));
    expect(find.text('1234567890128'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    for (final controller in controllers.values) {
      controller.dispose();
    }
  });
}
