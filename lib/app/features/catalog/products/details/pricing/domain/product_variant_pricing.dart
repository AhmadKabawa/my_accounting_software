class ProductVariantPricing {
  const ProductVariantPricing({
    required this.variantId, required this.sku, this.colorName, this.sizeName,
    required this.isActive, required this.quantityOnHand, this.manualPrice,
    this.manualPriceId, this.manualValidFrom, required this.hasFuturePrice,
    this.effectivePrice, this.effectiveCurrencyId, required this.priceSource,
    this.winningRuleId, this.winningRuleName, this.lastPurchaseCost,
    this.averageCost, this.profitMargin,
  });
  final int variantId;
  final String sku;
  final String? colorName, sizeName;
  final bool isActive, hasFuturePrice;
  final String quantityOnHand, priceSource;
  final String? manualPrice, manualValidFrom, effectivePrice;
  final int? manualPriceId, effectiveCurrencyId, winningRuleId;
  final String? winningRuleName, lastPurchaseCost, averageCost, profitMargin;
}
class ProductPriceMutationResult {
  const ProductPriceMutationResult({required this.updatedCount, required this.deletedFutureCount});
  final int updatedCount, deletedFutureCount;
}
class ProductCostPreview {
  const ProductCostPreview({required this.variantId, required this.quantityOnHand,
    this.oldAverageCost, required this.newAverageCost, this.valuationDelta});
  final int variantId;
  final String quantityOnHand, newAverageCost;
  final String? oldAverageCost, valuationDelta;
}