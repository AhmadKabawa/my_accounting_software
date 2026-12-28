import 'package:decimal/decimal.dart';

import 'pos_models.dart';

enum PosCatalogSort {
  name('NAME'),
  bestSelling('BEST_SELLING');

  const PosCatalogSort(this.wireValue);
  final String wireValue;
}

/// Decimal text is preserved at the API boundary, never rounded via double.
final class PosCatalogProduct {
  PosCatalogProduct(PosJson json)
    : productId = json['product_id'] as int,
      name = json['name'] as String,
      categoryId = json['category_id'] as int?,
      image = json['image'] as String?,
      priceMin = _optionalDecimal(json['price_min']),
      priceMax = _optionalDecimal(json['price_max']),
      available = posDecimal(json['available']),
      variantCount = json['variant_count'] as int,
      singleVariantId = json['single_variant_id'] as int?,
      matchedVariantId = json['matched_variant_id'] as int?;

  final int productId, variantCount;
  final String name;
  final int? categoryId, singleVariantId, matchedVariantId;
  final String? image;
  final Decimal? priceMin, priceMax;
  final Decimal available;
}

final class PosProductVariant {
  PosProductVariant(PosJson json)
    : variantId = json['variant_id'] as int,
      color = json['color'] as String?,
      size = json['size'] as String?,
      barcode = json['barcode'] as String?,
      price = _optionalDecimal(json['price']),
      available = posDecimal(json['available']),
      image = json['image'] as String?,
      swatchHex = json['swatch_hex'] as String?;

  final int variantId;
  final String? color, size, barcode, image, swatchHex;
  final Decimal? price;
  final Decimal available;
}

final class PosCatalogCategory {
  PosCatalogCategory(PosJson json)
    : categoryId = json['category_id'] as int,
      name = json['name'] as String,
      productCount = json['product_count'] as int,
      sold30d = posDecimal(json['sold_30d']);

  final int categoryId, productCount;
  final String name;
  final Decimal sold30d;
}

Decimal? _optionalDecimal(Object? raw) => raw == null ? null : posDecimal(raw);

final class PosShiftBalanceLine {
  const PosShiftBalanceLine(this.json);
  final PosJson json;
  int get currencyId => json['currency_id'] as int;
  String get currencyCode => json['currency_code'] as String;
  String get paymentMethod => json['payment_method'] as String;
  int get accountId => json['account_id'] as int;
  Decimal get opening => posDecimal(json['opening']);
  Decimal get receipts => posDecimal(json['receipts']);
  Decimal get payouts => posDecimal(json['payouts']);
  Decimal get changeGiven => posDecimal(json['change_given']);
  Decimal get expected => posDecimal(json['expected']);
}

final class PosShiftBalances {
  const PosShiftBalances(this.json);
  final PosJson json;
  int get sessionId => json['session_id'] as int;
  DateTime get asOf => DateTime.parse(json['as_of'] as String);
  List<PosShiftBalanceLine> get lines =>
      posRows(json['lines']).map(PosShiftBalanceLine.new).toList();
}

final class PosCustomerCurrencyBalance {
  const PosCustomerCurrencyBalance(this.json);
  final PosJson json;
  int get currencyId => json['currency_id'] as int;
  Decimal get balance => posDecimal(json['balance']);
  Decimal? get creditLimit => json['credit_limit'] == null
      ? null
      : posDecimal(json['credit_limit']);
}

final class PosCustomerContext {
  const PosCustomerContext(this.json);
  final PosJson json;
  int get id => json['id'] as int;
  String get name => json['name'] as String;
  int get currencyId => json['currency_id'] as int;
  Decimal get balance => posDecimal(json['balance']);
  List<PosCustomerCurrencyBalance> get balances =>
      posRows(json['balances']).map(PosCustomerCurrencyBalance.new).toList();
  int? get creditLimitCurrencyId => json['credit_limit_currency_id'] as int?;
  Decimal? get creditLimit => json['credit_limit'] == null
      ? null
      : posDecimal(json['credit_limit']);
}

/// Frozen sale snapshot remains untouched. Names are independently nullable.
final class PosReceiptIdentity {
  const PosReceiptIdentity(this.json);
  final PosJson json;
  String? get tradeName => json['trade_name'] as String?;
  String? get branchName => json['branch_name'] as String?;
}
