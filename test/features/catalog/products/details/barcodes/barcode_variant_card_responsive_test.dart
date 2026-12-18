import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in const [390.0, 768.0, 1366.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        for (final dark in [false, true]) {
          testWidgets(
            'barcode variant card fits width=$width locale=$locale direction=$direction dark=$dark',
            (tester) async {
              useTranslations(locale);
              final section = ProductBarcodesSection(
                productId: 91,
                repository: ProductBarcodesRepositoryImpl(
                  ProductBarcodesRemoteDataSourceImpl(FakeCatalogApiClient()),
                ),
              );
              section.variants = const [
                ProductBarcodeVariant(id: 5, sku: 'MODEL-RED-SMALL'),
              ];
              section.entries = const [
                ProductBarcodeEntry(
                  id: 71,
                  variantId: 5,
                  barcode: '123456789012345678901234567890',
                  barcodeType: 'EAN13',
                  source: 'factory',
                  isPrimary: true,
                  isActive: true,
                ),
              ];
              final controller = TextEditingController();
              addTearDown(controller.dispose);

              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                home: Scaffold(
                  body: BarcodeVariantCard(
                    section: section,
                    variant: section.variants.single,
                    readOnly: false,
                    controller: controller,
                    barcodeType: 'EAN13',
                    isManualType: false,
                    barcodeTypes: const ['EAN13', 'CODE128'],
                    onBarcodeTypeChanged: (_) {},
                    onBarcodeChanged: (_) {},
                    onAddFactory: () async => true,
                    onGenerateInternal: () {},
                  ),
                ),
              );

              expect(find.byType(BarcodeVariantCard), findsOneWidget);
              expect(
                find.text('123456789012345678901234567890'),
                findsOneWidget,
              );
              await tester.tap(find.byType(AppButton).first);
              await tester.pumpAndSettle();
              expect(find.byType(TextField), findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }

  testWidgets('shared sales-units row uses inline factory barcode step', (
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
      ProductBarcodeVariant(id: 5, sku: 'MODEL-RED-SMALL'),
    ];
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    addTearDown(section.dispose);

    await pumpScreenMatrix(
      tester,
      width: 390,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: BarcodeVariantCard(
          section: section,
          variant: section.variants.single,
          readOnly: false,
          controller: controller,
          barcodeType: 'EAN13',
          isManualType: false,
          barcodeTypes: const ['EAN13', 'CODE128'],
          onBarcodeTypeChanged: (_) {},
          onBarcodeChanged: (_) {},
          onAddFactory: () async => true,
          onGenerateInternal: () {},
          useInlineFactoryForm: true,
        ),
      ),
    );

    await tester.tap(find.text('Add factory barcode'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await tester.enterText(find.byType(TextField), '4006381333931');
    await tester.tap(find.text('Add factory barcode'));
    await tester.pumpAndSettle();
    expect(find.text('4006381333931'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm'), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
