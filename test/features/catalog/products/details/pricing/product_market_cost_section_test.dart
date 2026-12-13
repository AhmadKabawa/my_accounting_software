import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_market_cost_section.dart';
import '../../../../../helpers/localized_app.dart';

class _NoopPricingRepository implements ProductPricingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MarketCostCubit extends ProductPricingCubit {
  _MarketCostCubit(ProductPricingState initial)
      : super(productId: 1, productPricing: _NoopPricingRepository()) {
    emit(initial);
  }
}

ProductPricingState _state({required bool available, bool includeForeignCurrency = false}) {
  final base = ProductPricingCurrency(
    id: 1, label: 'US Dollar', code: 'USD', isActive: true, isBase: true,
  );
  final currencies = <int, ProductPricingCurrency>{1: base};
  if (includeForeignCurrency) {
    currencies[2] = const ProductPricingCurrency(
      id: 2, label: 'Syrian Pound', code: 'SYP', isActive: true,
    );
  }
  return ProductPricingState(
    marketCostAvailable: available,
    variants: const [
      ProductVariantPricing(
        variantId: 10, sku: 'SKU-10', colorName: 'Black', sizeName: 'M',
        isActive: true, quantityOnHand: '0', hasFuturePrice: false,
        priceSource: 'NONE',
      ),
    ],
    currenciesById: currencies,
    baseCurrency: base,
  );
}

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('offers all, color and size scopes to cost managers', (tester) async {
    final cubit = _MarketCostCubit(_state(available: true));
    addTearDown(cubit.close);
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider<ProductPricingCubit>.value(
        value: cubit,
        child: const Scaffold(
          body: ProductMarketCostSection(
            state: ProductPricingState(
              marketCostAvailable: true,
              selectedVariantIds: {10},
              variants: [
                ProductVariantPricing(
                  variantId: 10, sku: 'SKU-10', colorName: 'Black', sizeName: 'M',
                  isActive: true, quantityOnHand: '0', hasFuturePrice: false,
                  priceSource: 'NONE',
                ),
              ],
              currenciesById: {
                1: ProductPricingCurrency(
                  id: 1, label: 'US Dollar', code: 'USD', isActive: true, isBase: true,
                ),
              },
              baseCurrency: ProductPricingCurrency(
                id: 1, label: 'US Dollar', code: 'USD', isActive: true, isBase: true,
              ),
            ),
            canManage: true,
          ),
        ),
      ),
    ));
    expect(find.text('Add market cost'), findsOneWidget);
    expect(find.text('By color'), findsOneWidget);
    expect(find.text('By size'), findsOneWidget);
    expect(find.text('Color: Black'), findsNothing);
    expect(find.text('Size: M'), findsNothing);
    expect(find.text('Selected variants'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('read-only cost viewers can inspect history but cannot add market cost', (tester) async {
    final cubit = _MarketCostCubit(_state(available: true));
    addTearDown(cubit.close);
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider<ProductPricingCubit>.value(
        value: cubit,
        child: Scaffold(
          body: ProductMarketCostSection(state: cubit.state, canManage: false),
        ),
      ),
    ));
    expect(find.text('Add market cost'), findsNothing);
    expect(find.text('Market cost history'), findsOneWidget);
  });

  testWidgets('does not offer currencies without an approved exchange rate', (tester) async {
    final cubit = _MarketCostCubit(_state(available: true, includeForeignCurrency: true));
    addTearDown(cubit.close);
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider<ProductPricingCubit>.value(
        value: cubit,
        child: Scaffold(
          body: ProductMarketCostSection(state: cubit.state, canManage: true),
        ),
      ),
    ));
    await tester.tap(find.text('Add market cost'));
    await tester.pumpAndSettle();
    expect(find.text('USD'), findsOneWidget);
    expect(find.text('SYP'), findsNothing);
    expect(find.textContaining('Some currencies have no approved exchange rate'), findsOneWidget);
  });

  testWidgets('shows an unavailable state when market-cost RPCs are missing', (tester) async {
    final cubit = _MarketCostCubit(_state(available: false));
    addTearDown(cubit.close);
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider<ProductPricingCubit>.value(
        value: cubit,
        child: Scaffold(
          body: ProductMarketCostSection(state: cubit.state, canManage: true),
        ),
      ),
    ));
    expect(find.textContaining('Market cost is not available yet'), findsOneWidget);
    expect(find.text('Add market cost'), findsNothing);
  });
}
