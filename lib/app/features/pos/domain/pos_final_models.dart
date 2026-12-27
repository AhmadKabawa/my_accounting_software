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
  const PosCatalogProduct(this.json);
  final PosJson json;
  int get productId => json['product_id'] as int;
  String get name => json['name'] as String;
  int? get categoryId => json['category_id'] as int?;
  String? get image => json['image'] as String?;
  Decimal? get priceMin =>
      json['price_min'] == null ? null : posDecimal(json['price_min']);
  Decimal? get priceMax =>
      json['price_max'] == null ? null : posDecimal(json['price_max']);
  Decimal get available => posDecimal(json['available']);
  int get variantCount => json['variant_count'] as int;
  int? get singleVariantId => json['single_variant_id'] as int?;
  int? get matchedVariantId => json['matched_variant_id'] as int?;
}

final class PosProductVariant {
  const PosProductVariant(this.json);
  final PosJson json;
  int get variantId => json['variant_id'] as int;
  String? get color => json['color'] as String?;
  String? get size => json['size'] as String?;
  String? get barcode => json['barcode'] as String?;
  Decimal? get price =>
      json['price'] == null ? null : posDecimal(json['price']);
  Decimal get available => posDecimal(json['available']);
  String? get image => json['image'] as String?;
}

final class PosCatalogCategory {
  const PosCatalogCategory(this.json);
  final PosJson json;
  int get categoryId => json['category_id'] as int;
  String get name => json['name'] as String;
  int get productCount => json['product_count'] as int;
  Decimal get sold30d => posDecimal(json['sold_30d']);
}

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
