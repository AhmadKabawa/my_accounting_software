import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in const [390.0, 768.0, 1366.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        testWidgets(
          'barcode matrix panel fits width=$width locale=$locale direction=$direction',
          (tester) async {
            useTranslations(locale);
            final section = ProductBarcodesSection(
              productId: 91,
              repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(FakeCatalogApiClient())),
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

            await pumpScreenMatrix(
              tester,
              width: width,
              direction: direction,
              dark: false,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: BarcodeMatrixPanel(
                    section: section,
                    readOnly: false,
                    noColorLabel: 'No color',
                    noSizeLabel: 'No size',
                  ),
                ),
              ),
            );

            expect(find.byType(BarcodeMatrixPanel), findsOneWidget);
            expect(find.byType(TextField), findsNWidgets(2));
            expect(
              tester.widget<TextField>(find.byType(TextField).first).enabled,
              isTrue,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
  testWidgets('long primary barcode remains fully readable in code style', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(FakeCatalogApiClient())),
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
        barcode: '123456789012345678901234567890',
        barcodeType: 'CODE128',
        source: 'factory',
        isPrimary: true,
        isActive: true,
      ),
    ];

    await pumpScreenMatrix(
      tester,
      width: 390,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: SingleChildScrollView(
          child: BarcodeMatrixPanel(
            section: section,
            readOnly: false,
            noColorLabel: 'No color',
            noSizeLabel: 'No size',
          ),
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Text && widget.data == '123456789012345678901234567890',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

}
