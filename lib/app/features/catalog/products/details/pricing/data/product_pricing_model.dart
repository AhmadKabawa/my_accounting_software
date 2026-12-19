import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/core/contracts/pricing/pricing_ui_status.dart';

class ProductVariantPricingModel {
  const ProductVariantPricingModel(this.json);
  final Map<String, dynamic> json;
  static int _int(Object? value) => int.parse(value.toString());
  static String? _optional(Object? value) =>
      value == null ? null : value.toString();
  ProductVariantPricing toEntity() => ProductVariantPricing(
    variantId: _int(json['variant_id']),
    sku: (json['sku'] ?? '').toString(),
    colorName: _optional(json['color_name']),
    sizeName: _optional(json['size_name']),
    isActive: json['is_active'] as bool? ?? false,
    quantityOnHand: _optional(json['quantity_on_hand']),
    manualPrice: _optional(json['manual_price']),
    manualPriceId: json['manual_price_id'] == null
        ? null
        : _int(json['manual_price_id']),
    manualValidFrom: _optional(json['manual_valid_from']),
    manualValidTo: _optional(json['manual_valid_to']),
    hasFuturePrice: json['has_future_price'] as bool? ?? false,
    effectivePrice: _optional(json['effective_price']),
    effectiveCurrencyId: json['effective_currency_id'] == null
        ? null
        : _int(json['effective_currency_id']),
    priceSource: (json['price_source'] ?? 'NONE').toString(),
    winningRuleId: json['winning_rule_id'] == null
        ? null
        : _int(json['winning_rule_id']),
    winningRuleName: _optional(json['winning_rule_name']),
    lastPurchaseCost: _optional(json['last_purchase_cost']),
    averageCost: _optional(json['average_cost']),
    profitMargin: _optional(json['profit_margin']),
  );
}

class ProductPricingDetailModel {
  const ProductPricingDetailModel(this.json);
  final Map<String, dynamic> json;
  ProductPricingDetail toEntity() => ProductPricingDetail(
    variantId: int.parse(json['variant_id'].toString()),
    sku: json['sku']?.toString(),
    effectivePrice: json['effective_price']?.toString(),
    effectiveCurrencyId: json['effective_currency_id'] == null
        ? null
        : int.parse(json['effective_currency_id'].toString()),
    priceSource: json['price_source']?.toString(),
    manualPrice: json['manual_price']?.toString(),
    manualPriceId: json['manual_price_id'] == null
        ? null
        : int.parse(json['manual_price_id'].toString()),
    originalAmount: json['original_amount']?.toString(),
    originalCurrencyId: json['original_currency_id'] == null
        ? null
        : int.parse(json['original_currency_id'].toString()),
    entrySource: json['entry_source']?.toString(),
    fixedNonBase: json['fixed_non_base'] as bool? ?? false,
  );
}

class ProductRulePricingModel {
  const ProductRulePricingModel(this.json);
  final Map<String, dynamic> json;
  static int _int(Object? value) => int.parse(value.toString());
  static String? _optional(Object? value) =>
      value == null ? null : value.toString();
  ProductRulePricing toEntity() => ProductRulePricing(
    variantId: _int(json['variant_id']),
    ruleId: json['rule_id'] == null ? null : _int(json['rule_id']),
    ruleName: _optional(json['rule_name']),
    ruleMethod: _optional(json['rule_method']),
    rulePercentage: _optional(json['rule_percentage']),
    ruleCostBasis: _optional(json['rule_cost_basis']),
    baseCost: _optional(json['base_cost']),
    rulePrice: _optional(json['rule_price']),
    status: PricingUiStatus.fromServer(json['rule_status']),
  );
}

class ProductApplicableRuleModel {
  const ProductApplicableRuleModel(this.json);
  final Map<String, dynamic> json;
  ProductApplicableRule toEntity() => ProductApplicableRule(
    ruleId: int.parse(json['rule_id'].toString()),
    ruleName: (json['rule_name'] ?? '').toString(),
    method: (json['rule_method'] ?? '').toString(),
    percentage: json['rule_percentage'].toString(),
    priority: int.parse(json['priority'].toString()),
    rank: int.parse(json['rank'].toString()),
    isWinning: json['is_winning'] as bool? ?? false,
    scopeType: (json['scope_type'] ?? 'global').toString(),
    costBasis: json['rule_cost_basis']?.toString(),
  );
}

class ProductRuleAssignmentModel {
  const ProductRuleAssignmentModel(this.json);
  final Map<String, dynamic> json;
  ProductRuleAssignment toEntity() {
    final matches = json['matched_via'];
    final matchedVia = matches is List
        ? matches
              .whereType<Map>()
              .map(
                (row) =>
                    (row['target_name'] ?? row['target_type'] ?? '').toString(),
              )
              .where((value) => value.isNotEmpty)
              .toList()
        : <String>[];
    List<int> ids(String key) {
      final value = json[key];
      return value is List
          ? value.map((item) => int.parse(item.toString())).toList()
          : const <int>[];
    }

    return ProductRuleAssignment(
      ruleId: int.parse(json['rule_id'].toString()),
      hasDirectTarget: json['has_direct_target'] as bool? ?? false,
      isSystem: json['is_system'] as bool? ?? false,
      matchedVia: matchedVia,
      priceListIds: ids('price_list_ids'),
      winningPriceListIds: ids('winning_price_list_ids'),
    );
  }
}

class ProductPriceAlertModel {
  const ProductPriceAlertModel(this.json);
  final Map<String, dynamic> json;
  ProductPriceAlert toEntity() => ProductPriceAlert(
    priceListId: int.parse(json['price_list_id'].toString()),
    variantId: int.parse(json['variant_id'].toString()),
    alertType: (json['alert_type'] ?? '').toString(),
    status: (json['status'] ?? '').toString(),
    effectivePrice: json['effective_price']?.toString(),
    rulePrice: json['rule_price']?.toString(),
    difference: json['difference']?.toString(),
  );
}

class ProductPriceMutationModel {
  const ProductPriceMutationModel(this.json);
  final Map<String, dynamic> json;
  ProductPriceMutationResult toEntity() => ProductPriceMutationResult(
    updatedCount: int.parse(
      (json['updated_count'] ?? json['closed_count'] ?? 0).toString(),
    ),
    deletedFutureCount: int.parse(
      (json['deleted_future_count'] ?? 0).toString(),
    ),
  );
}

class ProductCostPreviewModel {
  const ProductCostPreviewModel(this.json);
  final Map<String, dynamic> json;
  ProductCostPreview toEntity() => ProductCostPreview(
    variantId: int.parse(json['variant_id'].toString()),
    quantityOnHand: (json['quantity_on_hand'] ?? '0').toString(),
    oldAverageCost: json['old_average_cost']?.toString(),
    newAverageCost: (json['new_average_cost'] ?? '0').toString(),
    valuationDelta: json['valuation_delta']?.toString(),
  );
}
