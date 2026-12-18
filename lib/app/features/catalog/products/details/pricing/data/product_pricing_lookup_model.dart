import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class ProductPricingPriceListModel {
  const ProductPricingPriceListModel(this.json);
  final Map<String, dynamic> json;

  ProductPricingPriceList toEntity() {
    final currency = json['currencies'] as Map<String, dynamic>? ?? const {};
    return ProductPricingPriceList(
      id: int.parse(json['id'].toString()),
      name: json['name'].toString(),
      currencyId: int.parse(json['currency_id'].toString()),
      currencyCode: (currency['code'] ?? '').toString(),
      currencyName: (currency['name'] ?? '').toString(),
      priceType: (json['price_type'] ?? 'retail').toString(),
      isDefault: json['is_default'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? false,
    );
  }
}

class ProductPricingCurrencyModel {
  const ProductPricingCurrencyModel(this.json);
  final Map<String, dynamic> json;

  ProductPricingCurrency toEntity() => ProductPricingCurrency(
    id: int.parse(json['id'].toString()),
    label: (json['name'] ?? json['code'] ?? '').toString(),
    code: (json['code'] ?? '').toString(),
    isActive: json['is_active'] as bool? ?? false,
    symbol: json['symbol']?.toString(),
    decimalPlaces: json['decimal_places'] == null
        ? null
        : int.parse(json['decimal_places'].toString()),
    roundingIncrement: json['rounding_increment']?.toString(),
    roundingMethod: json['rounding_method']?.toString(),
    isBase: json['is_base'] as bool? ?? false,
  );
}

class ProductPricingExchangeRateModel {
  const ProductPricingExchangeRateModel(this.json);
  final Map<String, dynamic> json;

  ProductPricingExchangeRate toEntity() => ProductPricingExchangeRate(
    fromCurrencyId: int.parse(json['from_currency_id'].toString()),
    toCurrencyId: int.parse(json['to_currency_id'].toString()),
    rate: json['rate'].toString(),
    rateDate: DateTime.parse(json['rate_date'].toString()),
  );
}
