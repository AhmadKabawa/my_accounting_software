import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets(
    'margin is one decimal place with a percent sign and LTR isolates',
    (tester) async {
      useTranslations(const Locale('en'));
      late String formatted;
      late String zero;
      late String unavailable;
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Builder(
            builder: (context) {
              formatted = ProductPricingFormatters.formatMargin(
                context,
                '12.3456',
              );
              zero = ProductPricingFormatters.formatMargin(context, '0');
              unavailable = ProductPricingFormatters.formatMargin(
                context,
                null,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(formatted, '\u206612.3%\u2069');
      expect(zero, '\u20660.0%\u2069');
      expect(unavailable, isNotEmpty);
    },
  );

  testWidgets(
    'base currency display is approximate and unavailable without a rate',
    (tester) async {
      useTranslations(const Locale('en'));
      late String converted;
      late String unavailable;
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Builder(
            builder: (context) {
              const base = ProductPricingCurrency(
                id: 1,
                label: 'US Dollar',
                code: 'USD',
                isActive: true,
                symbol: r'$',
                decimalPlaces: 2,
                roundingIncrement: '0.01',
                roundingMethod: 'HALF_UP',
                isBase: true,
              );
              converted =
                  ProductPricingFormatters.formatBaseCurrencyApproximation(
                    context,
                    '100',
                    base,
                    '0.5',
                    true,
                  );
              unavailable =
                  ProductPricingFormatters.formatBaseCurrencyApproximation(
                    context,
                    '100',
                    base,
                    null,
                    true,
                  );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(converted, contains('≈'));
      expect(converted, contains('50.00'));
      expect(unavailable, 'No exchange rate');
    },
  );

  testWidgets(
    'base-currency price remains approximate without requiring an exchange rate',
    (tester) async {
      useTranslations(const Locale('en'));
      late String formatted;
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Builder(
            builder: (context) {
              const base = ProductPricingCurrency(
                id: 1,
                label: 'US Dollar',
                code: 'USD',
                isActive: true,
                symbol: r'$',
                decimalPlaces: 2,
                roundingIncrement: '0.01',
                roundingMethod: 'HALF_UP',
                isBase: true,
              );
              formatted =
                  ProductPricingFormatters.formatBaseCurrencyApproximation(
                    context,
                    '10.00',
                    base,
                    null,
                    true,
                    isAlreadyBaseCurrency: true,
                  );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(formatted, contains('≈'));
      expect(formatted, contains('10.00'));
      expect(formatted, isNot(contains('No exchange rate')));
    },
  );

  testWidgets(
    'base-currency approximation does not require currency metadata',
    (tester) async {
      useTranslations(const Locale('en'));
      late String formatted;
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Builder(
            builder: (context) {
              formatted =
                  ProductPricingFormatters.formatBaseCurrencyApproximation(
                    context,
                    '10.00',
                    null,
                    null,
                    true,
                    isAlreadyBaseCurrency: true,
                  );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(formatted, contains('≈'));
      expect(formatted, contains('10.00'));
      expect(formatted, isNot(contains('No exchange rate')));
    },
  );

  test('manual price comparison distinguishes higher, lower and equal', () {
    expect(
      ProductPricingFormatters.compareManualToRule('120', '100'),
      RulePriceComparison.manualHigher,
    );
    expect(
      ProductPricingFormatters.compareManualToRule('80', '100'),
      RulePriceComparison.manualLower,
    );
    expect(
      ProductPricingFormatters.compareManualToRule('100.00', '100'),
      RulePriceComparison.matches,
    );
    expect(
      ProductPricingFormatters.compareManualToRule(null, '100'),
      RulePriceComparison.unavailable,
    );
  });

  testWidgets(
    'difference formatter includes absolute and relative difference',
    (tester) async {
      useTranslations(const Locale('en'));
      late String formatted;
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Builder(
            builder: (context) {
              formatted = ProductPricingFormatters.formatRuleDifference(
                context,
                '120',
                '100',
                const ProductPricingPriceList(
                  id: 1,
                  name: 'Retail',
                  currencyId: 1,
                  currencyCode: 'USD',
                  currencyName: 'US Dollar',
                  priceType: 'retail',
                  isDefault: true,
                  isActive: true,
                ),
                2,
                'HALF_UP',
                '0.01',
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(formatted, contains('20.0%'));
      expect(formatted, contains('+'));
    },
  );
}
