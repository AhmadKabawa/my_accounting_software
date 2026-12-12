import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost.dart';\n\nclass ProductMarketCostModel {
  const ProductMarketCostModel(this.json);
  final Map<String, dynamic> json;

  static String? _optional(Object? value) => value == null ? null : value.toString();

  ProductMarketCost toEntity() => ProductMarketCost(
    id: json['id'] == null ? null : int.parse(json['id'].toString()),
    variantId: int.parse(json['variant_id'].toString()),
    inputAmount: _optional(json['input_amount']),
    inputCurrencyId: json['input_currency_id'] == null ? null : int.parse(json['input_currency_id'].toString()),
    baseCost: _optional(json['cost_base']),
    exchangeRate: _optional(json['exchange_rate']),
    reason: _optional(json['reason']),
    createdBy: _optional(json['created_by']),
    createdAt: _optional(json['created_at']),
  );
}

class ProductMarketCost {
  const ProductMarketCost({
    this.id,
    required this.variantId,
    this.inputAmount,
    this.inputCurrencyId,
    this.baseCost,
    this.exchangeRate,
    this.reason,
    this.createdBy,
    this.createdAt,
  });
  final int? id;
  final int variantId;
  final String? inputAmount, baseCost, exchangeRate, reason, createdBy, createdAt;
  final int? inputCurrencyId;
}
