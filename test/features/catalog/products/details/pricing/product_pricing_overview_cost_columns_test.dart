import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import '../../../../../helpers/localized_app.dart';

class _NoopPricingRepository
    implements ProductPricingRepository, ProductMarketCostRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> pumpOverview(
    WidgetTester tester, {
    required bool canViewCosts,
    SalesUnitsQuery query = const SalesUnitsQuery(priceListIds: {1}),
  }) async {
    const row = ProductVariantPricing(
      variantId: 1,
      sku: 'SKU-001',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: true,
      manualValidFrom: '2026-01-01',
      manualValidTo: '2026-12-31',
      effectiveCurrencyId: 1,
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
    final viewController = SalesUnitsViewController();
    final tableController = SalesUnitsTableController(
      viewController: viewController,
    );
    addTearDown(cubit.close);
    addTearDown(tableController.dispose);
    addTearDown(viewController.dispose);
    final state = ProductPricingState(
      loading: false,
      priceLists: const [list, secondList],
      selectedPriceList: list,
      variants: const [row],
      pricesByPriceList: const {
        1: [row],
        2: [row2],
      },
      baseCurrency: const ProductPricingCurrency(
        id: 1,
        label: 'US Dollar',
        code: 'USD',
        isActive: true,
        isBase: true,
      ),
    );
    await tester.pumpWidget(
      buildTestApp(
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
                tableController: tableController,
                salesUnitsQuery: query,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('main price table includes cost columns for cost viewers', (
    tester,
  ) async {
    useTranslations(const Locale('ar'));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpOverview(tester, canViewCosts: true);

    expect(find.text('متوسط التكلفة'), findsOneWidget);
    expect(find.text('آخر سعر شراء'), findsOneWidget);
    expect(find.text('هامش الربح'), findsOneWidget);
    expect(find.text('عملة السعر'), findsOneWidget);
    expect(find.text('ساري من'), findsOneWidget);
    expect(find.text('ساري حتى'), findsOneWidget);
    expect(find.text('2026-12-31'), findsOneWidget);
    expect(find.text('سعر مستقبلي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'main price table removes cost columns entirely without permission',
    (tester) async {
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
    },
  );
  testWidgets(
    'all-lists view adds list columns without moving the section title',
    (tester) async {
      useTranslations(const Locale('ar'));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 900);
      addTearDown(tester.view.reset);

      await pumpOverview(
        tester,
        canViewCosts: true,
        query: const SalesUnitsQuery(),
      );
      final title = find.text('أسعار المتغيرات في كل القوائم');
      final before = tester.getTopLeft(title).dy;

      expect(find.text('مفرق (USD)'), findsOneWidget);
      expect(find.text('جملة (USD)'), findsOneWidget);
      expect(find.text('متوسط التكلفة'), findsNothing);
      expect(tester.getTopLeft(title).dy, before);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'main pricing table has no overflow at 360, 900 and 1200 widths',
    (tester) async {
      useTranslations(const Locale('ar'));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final width in [360.0, 900.0, 1200.0]) {
        tester.view.physicalSize = Size(width, 900);
        await pumpOverview(tester, canViewCosts: true);
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
    },
  );

  testWidgets(
    'shared price adapter keeps drafts visible and disables draft price cells',
    (tester) async {
      useTranslations(const Locale('en'));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const list = ProductPricingPriceList(
        id: 1,
        name: 'Retail',
        currencyId: 1,
        currencyCode: 'USD',
        currencyName: 'US Dollar',
        priceType: 'retail',
        isDefault: true,
        isActive: true,
      );
      const saved = ProductVariantPricing(
        variantId: 7,
        sku: 'SKU-SAVED-7',
        colorName: 'Blue',
        sizeName: 'M',
        isActive: true,
        quantityOnHand: '2',
        hasFuturePrice: false,
        effectivePrice: '10',
        priceSource: 'MANUAL',
      );
      final repository = _NoopPricingRepository();
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: repository,
        marketCostPricing: repository,
      );
      final viewController = SalesUnitsViewController();
      final tableController = SalesUnitsTableController(
        viewController: viewController,
      );
      addTearDown(cubit.close);
      addTearDown(tableController.dispose);
      addTearDown(viewController.dispose);

      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: BlocProvider.value(
            value: cubit,
            child: Scaffold(
              body: SingleChildScrollView(
                child: ProductPricingOverviewSection(
                  state: const ProductPricingState(
                    loading: false,
                    priceLists: [list],
                    selectedPriceList: list,
                    variants: [saved],
                  ),
                  canManage: false,
                  canViewCosts: false,
                  showLocalFilters: false,
                  tableController: tableController,
                  salesUnitsQuery: const SalesUnitsQuery(),
                  pendingDraftRows: const [
                    {
                      'temp_id': 'draft-price-7',
                      'product_color_name': 'Blue',
                      'size_name': 'L',
                      'sku': 'SKU-DRAFT-7',
                      'is_active': true,
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(SalesUnitsTable<SalesUnitsTableRow<Object>>),
        findsOneWidget,
      );
      expect(find.textContaining('SKU-SAVED-7'), findsOneWidget);
      expect(find.textContaining('SKU-DRAFT-7'), findsOneWidget);
      expect(
        find.byTooltip(SalesUnitsKeys.bulkSkipDraftRequiresSave.en),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
