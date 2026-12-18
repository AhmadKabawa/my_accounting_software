import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';

void main() {
  test('margin uses base currency selling price and cost', () {
    expect(
      num.parse(
        ProductPricingFormatters.calculateMarginPercent(
          sellingPrice: '100',
          costInBaseCurrency: '60',
          priceIsBaseCurrency: true,
        )!,
      ),
      closeTo(40, 0.000001),
    );
  });

  test(
    'margin converts selling price into base currency before calculating',
    () {
      expect(
        num.parse(
          ProductPricingFormatters.calculateMarginPercent(
            sellingPrice: '50',
            costInBaseCurrency: '60',
            priceIsBaseCurrency: false,
            exchangeRate: '2',
            rateIsPriceToBase: true,
          )!,
        ),
        closeTo(40, 0.000001),
      );
    },
  );

  test('missing cost, missing rate and zero price are unavailable', () {
    expect(
      ProductPricingFormatters.calculateMarginPercent(
        sellingPrice: '100',
        costInBaseCurrency: null,
        priceIsBaseCurrency: true,
      ),
      isNull,
    );
    expect(
      ProductPricingFormatters.calculateMarginPercent(
        sellingPrice: '100',
        costInBaseCurrency: '50',
        priceIsBaseCurrency: false,
      ),
      isNull,
    );
    expect(
      ProductPricingFormatters.calculateMarginPercent(
        sellingPrice: '0',
        costInBaseCurrency: '50',
        priceIsBaseCurrency: true,
      ),
      isNull,
    );
  });
}
