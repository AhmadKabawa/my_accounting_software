import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcodes_block_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  testWidgets('barcode view defaults to variant cards without matrix mode', (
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
      ProductBarcodeVariant(
        id: -1,
        tempId: 'draft-red-m',
        sku: 'MODEL-DRAFT-RED-M',
        colorName: 'Red',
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
      ProductBarcodeEntry(
        id: 72,
        variantId: 5,
        barcode: 'INTERNAL-128',
        barcodeType: 'CODE128',
        source: 'internal',
        isPrimary: false,
        isActive: true,
      ),
    ];
    final registry = ProductDraftRegistry();
    final viewController = SalesUnitsViewController();
    final scope = ProductDetailsScope(
      productId: 91,
      readOnly: false,
      canManage: true,
      registry: registry,
      salesUnitsViewController: viewController,
    );
    addTearDown(() {
      scope.dispose();
      registry.dispose();
      section.dispose();
    });
    var generateMissingCount = 0;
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
            scope: scope,
            salesUnitsController: viewController,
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
            onAddFactory: (_) async => true,
            onGenerateInternal: (_) => () {},
            onGenerateInternalForEmpty: () async {
              generateMissingCount++;
            },
            advancedVariantId: null,
            onAdvancedVariantChanged: (_) {},
          ),
        ),
      ),
    );

    expect(
      find.byType(SalesUnitsTable<SalesUnitsTableRow<Object>>),
      findsOneWidget,
    );
    expect(find.byType(BarcodeVariantCard), findsNothing);
    expect(
      find.textContaining('Factory barcode: 1234567890128'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Internal barcode: INTERNAL-128'),
      findsOneWidget,
    );
    expect(find.textContaining('MODEL-DRAFT-RED-M'), findsOneWidget);
    await tester.pump();
    expect(
      scope.salesUnitsPanelOpeners.containsKey(SalesUnitsTab.barcode),
      isTrue,
    );
    scope.salesUnitsPanelOpeners[SalesUnitsTab.barcode]!(
      SalesUnitsAction.generateBarcode,
    );
    await tester.pump();
    expect(scope.desktopSidePanel.value, isNotNull);
    expect(generateMissingCount, 0);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    for (final controller in controllers.values) {
      controller.dispose();
    }
  });
}
