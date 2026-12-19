import 'package:accounting_software/app/core/foundation/money/money.dart';

/// A read-only cost row joined to its product variant and currency.
class CostEntry {
  const CostEntry({
    required this.variantId,
    required this.productId,
    required this.productName,
    required this.sku,
    required this.currencyId,
    required this.currencyCode,
    this.currencyDecimalPlaces = 2,
    this.currencyRoundingIncrement = '0',
    this.currencyRoundingMethod = 'HALF_UP',
    required this.averageCost,
    required this.updatedAt,
    this.lastPurchaseCost,
    this.colorName,
    this.sizeName,
  });

  final int variantId;
  final int productId;
  final String productName;
  final String sku;
  final int currencyId;
  final String currencyCode;
  final int currencyDecimalPlaces;
  final String currencyRoundingIncrement;
  final String currencyRoundingMethod;
  final String averageCost;
  final String? lastPurchaseCost;
  final String? colorName;
  final String? sizeName;
  final DateTime? updatedAt;

  factory CostEntry.fromJson(Map<String, dynamic> json) {
    final variant = json['product_variants'] as Map<String, dynamic>? ?? const {};
    final product = variant['products'] as Map<String, dynamic>? ?? const {};
    final currency = json['currencies'] as Map<String, dynamic>? ?? const {};
    final color = variant['colors'] as Map<String, dynamic>? ?? const {};
    final size = variant['sizes'] as Map<String, dynamic>? ?? const {};
    return CostEntry(
      variantId: _integer(json['variant_id']),
      productId: _integer(product['id']),
      productName: (product['name'] ?? '').toString(),
      sku: (variant['sku'] ?? '').toString(),
      currencyId: _integer(json['currency_id']),
      currencyCode: (currency['code'] ?? '').toString(),
      currencyDecimalPlaces: int.tryParse((currency['decimal_places'] ?? 2).toString()) ?? 2,
      currencyRoundingIncrement: (currency['rounding_increment'] ?? '0').toString(),
      currencyRoundingMethod: (currency['rounding_method'] ?? 'HALF_UP').toString(),
      averageCost: _decimal(json['average_cost'], _integer(json['currency_id'])),
      lastPurchaseCost: json['last_purchase_cost'] == null
          ? null
          : _decimal(json['last_purchase_cost'], _integer(json['currency_id'])),
      colorName: color['name']?.toString(),
      sizeName: size['name']?.toString(),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()),
    );
  }
}

int _integer(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;
String _decimal(dynamic value, int currencyId) {
  final raw = value?.toString() ?? '0';
  if (value is String && raw.startsWith('0.') && raw.length > 2) {
    final fractionalDigits = raw.substring(2);
    if (fractionalDigits.isNotEmpty &&
        fractionalDigits.split('').every((digit) => digit == '0')) {
      return raw;
    }
  }
  return Money.fromRaw(raw, currencyId).toPlainString();
}
