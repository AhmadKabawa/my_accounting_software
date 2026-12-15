import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_cell.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_matrix_section.dart';
import '../../../../../helpers/localized_app.dart';

class _UnusedRepository implements ProductPricingRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('desktop price matrix disables unavailable combinations', (tester) async {
    useTranslations(const Locale('en'));
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = ProductPricingCubit(productId: 7, productPricing: _UnusedRepository());
    addTearDown(cubit.close);
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider.value(
        value: cubit,
        child: Scaffold(
          body: ProductPricingMatrixSection(
            state: _state(),
            canManage: true,
          ),
        ),
      ),
    ));
    expect(find.byType(AppMatrixEditor), findsOneWidget);
    expect(find.byType(MatrixCell), findsNWidgets(4));
    expect(find.byTooltip('Enable cell'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic RTL price matrix remains usable', (tester) async {
    useTranslations(const Locale('ar'));
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cubit = ProductPricingCubit(productId: 7, productPricing: _UnusedRepository());
    addTearDown(cubit.close);
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.rtl,
      home: BlocProvider.value(
        value: cubit,
        child: Scaffold(
          body: ProductPricingMatrixSection(state: _state(), canManage: true),
        ),
      ),
    ));
    expect(find.byType(AppMatrixEditor), findsOneWidget);
    expect(find.byType(MatrixCell), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile price matrix uses the responsive card layout', (tester) async {
    useTranslations(const Locale('en'));
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = ProductPricingCubit(productId: 7, productPricing: _UnusedRepository());
    addTearDown(cubit.close);
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider.value(
        value: cubit,
        child: Scaffold(
          body: ProductPricingMatrixSection(
            state: _state(),
            canManage: true,
          ),
        ),
      ),
    ));
    expect(find.byType(AppMatrixEditor), findsOneWidget);
    expect(find.byType(MatrixCell), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}

const _baseCurrency = ProductPricingCurrency(
  id: 1, label: 'US Dollar', code: 'USD', isActive: true, symbol: r'
  decimalPlaces: 2, roundingIncrement: '0.01', roundingMethod: 'HALF_UP', isBase: true,
);

ProductPricingState _state() => ProductPricingState(
  baseCurrency: _baseCurrency,
  currenciesById: const {1: _baseCurrency},
  selectedPriceList: const ProductPricingPriceList(
    id: 1, name: 'Retail', currencyId: 1, currencyCode: 'USD',
    currencyName: 'US Dollar', priceType: 'retail',
    isDefault: true, isActive: true,
  ),
  currencyDecimalPlaces: 2,
  variants: const [
    ProductVariantPricing(
      variantId: 1, sku: 'BLACK-S', colorName: 'Black', sizeName: 'S',
      isActive: true, quantityOnHand: '0', hasFuturePrice: false,
      manualPrice: '20', effectivePrice: '20', priceSource: 'MANUAL',
    ),
    ProductVariantPricing(
      variantId: 2, sku: 'BLACK-M', colorName: 'Black', sizeName: 'M',
      isActive: true, quantityOnHand: '0', hasFuturePrice: false,
      manualPrice: '21', effectivePrice: '21', priceSource: 'MANUAL',
    ),
    ProductVariantPricing(
      variantId: 3, sku: 'BLUE-S', colorName: 'Blue', sizeName: 'S',
      isActive: true, quantityOnHand: '0', hasFuturePrice: false,
      manualPrice: '22', effectivePrice: '22', priceSource: 'MANUAL',
    ),
  ],
);

  decimalPlaces: 2, roundingIncrement: '0.01', roundingMethod: 'HALF_UP', isBase: true,
);

ProductPricingState _state() => ProductPricingState(
  baseCurrency: _baseCurrency,
  currenciesById: const {1: _baseCurrency},
  selectedPriceList: const ProductPricingPriceList(
    id: 1, name: 'Retail', currencyId: 1, currencyCode: 'USD',
    currencyName: 'US Dollar', priceType: 'retail',
    isDefault: true, isActive: true,
  ),
  currencyDecimalPlaces: 2,
  variants: const [
    ProductVariantPricing(
      variantId: 1, sku: 'BLACK-S', colorName: 'Black', sizeName: 'S',
      isActive: true, quantityOnHand: '0', hasFuturePrice: false,
      manualPrice: '20', effectivePrice: '20', priceSource: 'MANUAL',
    ),
    ProductVariantPricing(
      variantId: 2, sku: 'BLACK-M', colorName: 'Black', sizeName: 'M',
      isActive: true, quantityOnHand: '0', hasFuturePrice: false,
      manualPrice: '21', effectivePrice: '21', priceSource: 'MANUAL',
    ),
    ProductVariantPricing(
      variantId: 3, sku: 'BLUE-S', colorName: 'Blue', sizeName: 'S',
      isActive: true, quantityOnHand: '0', hasFuturePrice: false,
      manualPrice: '22', effectivePrice: '22', priceSource: 'MANUAL',
    ),
  ],
);
