import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcodes_block_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  testWidgets('field errors are scoped to their variant, not the whole block', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(FakeCatalogApiClient())),
    );
    section.variants = const [
      ProductBarcodeVariant(id: 5, sku: 'MODEL-RED-S'),
      ProductBarcodeVariant(id: 6, sku: 'MODEL-BLUE-M'),
    ];
    final controllers = {
      5: TextEditingController(text: '4006381333932'),
      6: TextEditingController(text: '4006381333931'),
    };
    addTearDown(() {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    });

    await pumpScreenMatrix(
      tester,
      width: 1366,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: SingleChildScrollView(
          child: BarcodesBlockContent(
            section: section,
            salesUnitsQuery: const SalesUnitsQuery(),
            readOnly: false,
            hasUnsavedVariants: false,
            errorsByVariant: const {
              5: ProductBarcodesKeys.invalidCheckDigit,
            },
            isSaving: false,
            onSave: null,
            bulkRequestedCount: null,
            barcodeTypes: const ['EAN13', 'CODE128'],
            controllerFor: (id) => controllers[id]!,
            barcodeTypeFor: (_) => 'EAN13',
            isManualType: (_) => false,
            onBarcodeTypeChanged: (_) => (_) {},
            onBarcodeChanged: (_) => (_) {},
            onAddFactory: (_) async => true,
            onGenerateInternal: (_) => () {},
            onGenerateInternalForEmpty: () async {},
            advancedVariantId: null,
            onAdvancedVariantChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add factory barcode').first);
    await tester.pumpAndSettle();
    expect(
      find.text('The barcode check digit (last digit) is not valid.'),
      findsOneWidget,
    );
    expect(find.text('MODEL-RED-S'), findsOneWidget);
    expect(find.text('MODEL-BLUE-M'), findsOneWidget);
    expect(find.byType(ExpansionTile), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
