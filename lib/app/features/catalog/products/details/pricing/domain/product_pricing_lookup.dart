class ProductPricingPriceList {
  const ProductPricingPriceList({
    required this.id,
    required this.name,
    required this.currencyId,
    required this.currencyCode,
    required this.currencyName,
    required this.priceType,
    required this.isDefault,
    required this.isActive,
  });
  final int id;
  final String name;
  final int currencyId;
  final String currencyCode;
  final String currencyName;
  final String priceType;
  final bool isDefault;
  final bool isActive;
}

class ProductPricingCurrency {
  const ProductPricingCurrency({
    required this.id,
    required this.label,
    required this.code,
    required this.isActive,
    this.symbol,
    this.decimalPlaces,
    this.roundingIncrement,
    this.roundingMethod,
    this.isBase = false,
  });
  final int id;
  final String label;
  final String code;
  final bool isActive;
  final String? symbol;
  final int? decimalPlaces;
  final String? roundingIncrement;
  final String? roundingMethod;
  final bool isBase;
}

class ProductPricingExchangeRate {
  const ProductPricingExchangeRate({
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.rateDate,
  });
  final int fromCurrencyId;
  final int toCurrencyId;
  final String rate;
  final DateTime rateDate;
}
