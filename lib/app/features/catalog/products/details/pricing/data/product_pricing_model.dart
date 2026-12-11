import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
class ProductVariantPricingModel {
  const ProductVariantPricingModel(this.json);
  final Map<String,dynamic> json;
  static int _int(Object? value) => int.parse(value.toString());
  static String? _optional(Object? value) => value == null ? null : value.toString();
  ProductVariantPricing toEntity() => ProductVariantPricing(
    variantId: _int(json['variant_id']), sku: (json['sku'] ?? '').toString(),
    colorName: _optional(json['color_name']), sizeName: _optional(json['size_name']),
    isActive: json['is_active'] as bool? ?? false,
    quantityOnHand: (json['quantity_on_hand'] ?? '0').toString(),
    manualPrice: _optional(json['manual_price']),
    manualPriceId: json['manual_price_id'] == null ? null : _int(json['manual_price_id']),
    manualValidFrom: _optional(json['manual_valid_from']),
    hasFuturePrice: json['has_future_price'] as bool? ?? false,
    effectivePrice: _optional(json['effective_price']),
    effectiveCurrencyId: json['effective_currency_id'] == null ? null : _int(json['effective_currency_id']),
    priceSource: (json['price_source'] ?? 'NONE').toString(),
    winningRuleId: json['winning_rule_id'] == null ? null : _int(json['winning_rule_id']),
    winningRuleName: _optional(json['winning_rule_name']),
    lastPurchaseCost: _optional(json['last_purchase_cost']),
    averageCost: _optional(json['average_cost']),
    profitMargin: _optional(json['profit_margin']),
  );
}
class ProductPriceMutationModel {
  const ProductPriceMutationModel(this.json);
  final Map<String,dynamic> json;
  ProductPriceMutationResult toEntity() => ProductPriceMutationResult(
    updatedCount: int.parse((json['updated_count'] ?? json['closed_count'] ?? 0).toString()),
    deletedFutureCount: int.parse((json['deleted_future_count'] ?? 0).toString()),
  );
}
class ProductCostPreviewModel {
  const ProductCostPreviewModel(this.json);
  final Map<String,dynamic> json;
  ProductCostPreview toEntity() => ProductCostPreview(
    variantId: int.parse(json['variant_id'].toString()),
    quantityOnHand: (json['quantity_on_hand'] ?? '0').toString(),
    oldAverageCost: json['old_average_cost']?.toString(),
    newAverageCost: (json['new_average_cost'] ?? '0').toString(),
    valuationDelta: json['valuation_delta']?.toString(),
  );
}