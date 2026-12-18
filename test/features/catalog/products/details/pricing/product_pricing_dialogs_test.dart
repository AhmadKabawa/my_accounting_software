import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import '../../../../../helpers/localized_app.dart';

class _UnusedRepository implements ProductPricingRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'price editor uses the shared form shell, not a raw alert dialog',
    (tester) async {
      useTranslations(const Locale('en'));
      final cubit = ProductPricingCubit(
        productId: 7,
        productPricing: _UnusedRepository(),
      );
      const baseCurrency = ProductPricingCurrency(
        id: 1,
        label: 'US Dollar',
        code: 'USD',
        symbol: r'$',
        isActive: true,
        decimalPlaces: 2,
        roundingIncrement: '0.01',
        roundingMethod: 'HALF_UP',
        isBase: true,
      );
      cubit.emit(
        cubit.state.copyWith(
          baseCurrency: baseCurrency,
          currenciesById: const {1: baseCurrency},
        ),
      );
      addTearDown(cubit.close);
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
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: BlocProvider.value(
            value: cubit,
            child: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => ProductPricingDialogs.editPrice(
                    context,
                    [1],
                    const [
                      ProductVariantPricing(
                        variantId: 1,
                        sku: 'SKU-1',
                        isActive: true,
                        quantityOnHand: '0',
                        hasFuturePrice: true,
                        manualPrice: '10',
                        effectivePrice: '10',
                        priceSource: 'MANUAL',
                      ),
                    ],
                    list,
                    2,
                    'HALF_UP',
                    '0.01',
                    null,
                    true,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(AppFormDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(
        find.textContaining('1 variants will be updated in Retail'),
        findsOneWidget,
      );
    },
  );

  testWidgets('cost editor owns both form fields in the shared form shell', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final cubit = ProductPricingCubit(
      productId: 7,
      productPricing: _UnusedRepository(),
    );
    addTearDown(cubit.close);
    const currency = ProductPricingCurrency(
      id: 1,
      label: 'US Dollar',
      code: 'USD',
      symbol: r'$',
      isActive: true,
      decimalPlaces: 2,
      roundingIncrement: '0.01',
      roundingMethod: 'HALF_UP',
      isBase: true,
    );
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: BlocProvider.value(
          value: cubit,
          child: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () =>
                    ProductPricingCostDialog.edit(context, [1], 1, currency),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppFormDialog), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.textContaining('This replaces the variant'), findsOneWidget);
  });
}
