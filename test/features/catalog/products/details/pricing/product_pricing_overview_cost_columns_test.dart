import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import '../../../../../helpers/localized_app.dart';

class _NoopPricingRepository implements ProductPricingRepository, ProductMarketCostRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> pumpOverview(
    WidgetTester tester, {
    required bool canViewCosts,
  }) async {
    const row = ProductVariantPricing(
      variantId: 1,
      sku: 'SKU-001',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: false,
      effectivePrice: '100',
      priceSource: 'MANUAL',
      averageCost: '60',
      lastPurchaseCost: '65',
    );
    const row2 = ProductVariantPricing(
      variantId: 1,
      sku: 'SKU-001',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: false,
      effectivePrice: '120',
      priceSource: 'MANUAL',
      averageCost: '60',
      lastPurchaseCost: '65',
    );
    const list = ProductPricingPriceList(
      id: 1,
      name: 'مفرق',
      currencyId: 1,
      currencyCode: 'USD',
      currencyName: 'US Dollar',
      priceType: 'retail',
      isDefault: true,
      isActive: true,
    );
    const secondList = ProductPricingPriceList(
      id: 2,
      name: 'جملة',
      currencyId: 1,
      currencyCode: 'USD',
      currencyName: 'US Dollar',
      priceType: 'wholesale',
      isDefault: false,
      isActive: true,
    );
    final repository = _NoopPricingRepository();
    final cubit = ProductPricingCubit(
      productId: 1,
      productPricing: repository,
      marketCostPricing: repository,
    );
    final state = ProductPricingState(
      loading: false,
      priceLists: const [list, secondList],
      selectedPriceList: list,
      variants: const [row],
      pricesByPriceList: const {1: [row], 2: [row2]},
      baseCurrency: const ProductPricingCurrency(
        id: 1, label: 'US Dollar', code: 'USD', isActive: true, isBase: true,
      ),
    );
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.rtl,
      locale: const Locale('ar'),
      home: BlocProvider.value(
        value: cubit,
        child: Scaffold(
          body: SingleChildScrollView(
            child: ProductPricingOverviewSection(
              state: state,
              canManage: false,
              canViewCosts: canViewCosts,
              showLocalFilters: false,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    addTearDown(cubit.close);
  }

  testWidgets('main price table includes cost columns for cost viewers', (tester) async {
    useTranslations(const Locale('ar'));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpOverview(tester, canViewCosts: true);

    expect(find.text('متوسط التكلفة'), findsOneWidget);
    expect(find.text('آخر سعر شراء'), findsOneWidget);
    expect(find.text('هامش الربح'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('main price table removes cost columns entirely without permission', (tester) async {
    useTranslations(const Locale('ar'));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpOverview(tester, canViewCosts: false);

    expect(find.text('متوسط التكلفة'), findsNothing);
    expect(find.text('آخر سعر شراء'), findsNothing);
    expect(find.text('هامش الربح'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('all-lists view adds list columns without moving the section title', (tester) async {
    useTranslations(const Locale('ar'));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);

    await pumpOverview(tester, canViewCosts: true);
    final title = find.text('أسعار المتغيرات في كل القوائم');
    final before = tester.getTopLeft(title).dy;
    expect(find.text('جملة (USD)'), findsNothing);

    await tester.tap(find.text('كل القوائم'));
    await tester.pumpAndSettle();

    expect(find.text('جملة (USD)'), findsOneWidget);
    expect(tester.getTopLeft(title).dy, before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('main pricing table has no overflow at 360, 900 and 1200 widths', (tester) async {
    useTranslations(const Locale('ar'));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final width in [360.0, 900.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 900);
      await pumpOverview(tester, canViewCosts: true);
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
  });

}
