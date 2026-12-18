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
  final String? inputAmount,
      baseCost,
      exchangeRate,
      reason,
      createdBy,
      createdAt;
  final int? inputCurrencyId;
}
