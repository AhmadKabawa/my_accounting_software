import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_price_cards_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import '../../../../../helpers/localized_app.dart';

class _UnusedPricingRepository implements ProductPricingRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DialogPricingCubit extends ProductPricingCubit {
  _DialogPricingCubit(ProductPricingState initial)
      : super(productId: 7, productPricing: _UnusedPricingRepository()) {
    emit(initial);
  }
}

class _BarcodeRepositoryFake implements ProductBarcodesRepository {
  _BarcodeRepositoryFake(this.data);
  final ProductBarcodesData data;
  int loadCalls = 0;

  @override
  Future<Either<Failure, ProductBarcodesData>> load(int productId) async {
    loadCalls++;
    expect(productId, 7);
    return Right(data);
  }

  @override
  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode) async => const Right(null);
}

class _ScanServiceFake implements ScanService {
  @override
  ScanCapabilities get capabilities => const ScanCapabilities(keyboardWedge: true, camera: false);

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('loads barcodes directly when pricing opens and allows scanned variants to be removed', (tester) async {
    useTranslations(const Locale('en'));
    const priceList = ProductPricingPriceList(
      id: 1,
      name: 'Retail',
      currencyId: 1,
      currencyCode: 'USD',
      currencyName: 'US Dollar',
      priceType: 'retail',
      isDefault: true,
      isActive: true,
    );
    const variant = ProductVariantPricing(
      variantId: 10,
      sku: 'SKU-10',
      colorName: 'Black',
      sizeName: 'M',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: false,
      manualPrice: '25',
      effectivePrice: '25',
      priceSource: 'MANUAL',
    );
    final cubit = _DialogPricingCubit(ProductPricingState(
      productName: 'Test Product',
      priceLists: const [priceList],
      selectedPriceList: priceList,
      variants: const [variant],
      pricesByPriceList: const {1: [variant]},
    ));
    addTearDown(cubit.close);
    final barcodeRepository = _BarcodeRepositoryFake(const ProductBarcodesData(
      variants: [],
      entries: [
        ProductBarcodeEntry(
          id: 1,
          variantId: 10,
          barcode: '5901234123457',
          barcodeType: 'EAN13',
          source: 'manual',
          isPrimary: true,
          isActive: true,
        ),
      ],
    ));

    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider<ProductPricingCubit>.value(
        value: cubit,
        child: Builder(builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () {
              showAppFormDialog<PriceCardsRequest>(
                context,
                (_) => PricingPriceCardsDialog(
                  state: cubit.state,
                  cubit: cubit,
                  barcodeRepository: barcodeRepository,
                  scope: ProductDetailsScope(
                    productId: 7,
                    readOnly: false,
                    canManage: true,
                    registry: ProductDraftRegistry(),
                  ),
                  scanService: _ScanServiceFake(),
                  titleKey: ProductPricingKeys.priceCardsTitle,
                  selectionLabel: 'Selection',
                  colorLabel: 'Color',
                  sizeLabel: 'Size',
                  manualLabel: 'Manual',
                  scanLabel: 'Scan',
                  sizeLabelText: 'Card size',
                  layoutLabel: 'Layout',
                  thermalLabel: 'Thermal',
                  a4Label: 'A4',
                  previewLabel: 'Preview',
                  excludedLabel: 'Excluded',
                  missingBarcodeLabel: 'No barcode',
                  priceMissingLabel: 'Price missing',
                  rateMissingLabel: 'Rate missing',
                  invalidCopiesLabel: 'Invalid copies',
                  noEligibleVariantsLabel: 'No eligible variants',
                ),
              );
            },
            child: const Text('Open'),
          ),
        )),
      ),
    ));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(barcodeRepository.loadCalls, 1);
    expect(find.text('Test Product'), findsOneWidget);
    expect(find.text('5901234123457'), findsOneWidget);

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    final scanField = find.byType(TextFormField).first;
    await tester.enterText(scanField, '5901234123457');
    tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('SKU-10'), findsNWidgets(2));

    await tester.tap(find.text('SKU-10').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('SKU-10'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
