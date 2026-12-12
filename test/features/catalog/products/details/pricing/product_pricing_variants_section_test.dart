import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_record_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variants_section.dart';
import '../../../../../helpers/localized_app.dart';

class _UnusedRepository implements ProductPricingRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('pricing variants use a table on wide layouts', (tester) async {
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
          body: SizedBox(
            width: 1100,
            child: ProductPricingVariantsSection(
              state: _state(), canManage: false, canViewCosts: false,
              canManageCosts: false, modelPrice: null,
            ),
          ),
        ),
      ),
    ));
    expect(find.byType(AppDataTable<ProductVariantPricing>), findsOneWidget);
    expect(find.text('Manual price overrides the rule'), findsOneWidget);
    expect(find.textContaining('Base cost:'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cost section shows cost columns without price columns', (tester) async {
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
          body: SizedBox(
            width: 1100,
            child: ProductPricingVariantsSection(
              state: _state(), canManage: false, canViewCosts: true,
              canManageCosts: false, modelPrice: null, showCostsOnly: true,
            ),
          ),
        ),
      ),
    ));
    expect(find.text(ProductPricingKeys.price.en), findsNothing);
    expect(find.text(ProductPricingKeys.rulePrice.en), findsNothing);
    expect(find.text(ProductPricingKeys.averageCost.en), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pricing variants switch to compact cards on narrow layouts', (tester) async {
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
          body: SizedBox(
            width: 340,
            child: ProductPricingVariantsSection(
              state: _state(), canManage: false, canViewCosts: false,
              canManageCosts: false, modelPrice: null,
            ),
          ),
        ),
      ),
    ));
    expect(find.byType(AppRecordCard<ProductVariantPricing>), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

ProductPricingState _state() => ProductPricingState(
  selectedPriceList: const ProductPricingPriceList(
    id: 1, name: 'Retail', currencyId: 1, currencyCode: 'USD',
    currencyName: 'US Dollar', priceType: 'retail',
    isDefault: true, isActive: true,
  ),
  currencyDecimalPlaces: 2,
  currencyRoundingMethod: 'HALF_UP',
  currencyRoundingIncrement: '0.01',
  variants: const [
    ProductVariantPricing(
      variantId: 10, sku: 'SKU-10', colorName: 'Black', sizeName: 'M',
      isActive: true, quantityOnHand: null, hasFuturePrice: false,
      effectivePrice: '70.00', priceSource: 'MANUAL', manualPrice: '70.00',
    ),
  ],
  rulePrices: const [
    ProductRulePricing(
      variantId: 10, ruleId: 2, ruleName: 'Markup 20',
      ruleMethod: 'markup', rulePercentage: '20',
      ruleCostBasis: 'average', baseCost: '50',
      rulePrice: '60', status: ProductRulePriceStatus.ok,
    ),
  ],
);
