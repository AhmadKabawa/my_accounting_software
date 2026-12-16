enum PriceCardSize { mm50x30, mm70x50 }
enum PriceCardLayout { thermalPage, a4Grid, roll }

/// Immutable pricing data for one physical price card.
final class PricingPriceCard {
  const PricingPriceCard({
    required this.productName,
    required this.sku,
    required this.price,
    required this.currencyCode,
    this.colorName,
    this.sizeName,
    this.barcode,
    this.barcodeType,
    this.secondPrice,
    this.secondCurrencyCode,
    this.fixedNonBase = false,
    this.originalAmount,
    this.originalCurrencyCode,
    this.fixedNonBaseLabel,
    this.originalPriceLabel,
    this.secondFixedNonBase = false,
    this.secondOriginalAmount,
    this.secondOriginalCurrencyCode,
  });

  final String productName, sku, price, currencyCode;
  final String? colorName, sizeName, barcode, barcodeType;
  final String? secondPrice, secondCurrencyCode;
  final bool fixedNonBase, secondFixedNonBase;
  final String? originalAmount, originalCurrencyCode, fixedNonBaseLabel, originalPriceLabel;
  final String? secondOriginalAmount, secondOriginalCurrencyCode;

  bool get hasBarcode =>
      (barcode?.trim().isNotEmpty ?? false) &&
      (barcodeType?.trim().isNotEmpty ?? false);
}

/// Validated collection of cards and their requested copies.
final class PriceCardBatch {
  const PriceCardBatch({
    required this.cards,
    required this.copies,
    required this.size,
    required this.layout,
  });

  final List<PricingPriceCard> cards;
  final int copies;
  final PriceCardSize size;
  final PriceCardLayout layout;

  int get totalCards => cards.length * copies;

  List<PricingPriceCard> get expandedCards => [
    for (final card in cards)
      for (var copy = 0; copy < copies; copy++) card,
  ];

  void validate() {
    if (copies < 1 || copies > 50) {
      throw ArgumentError.value(copies, 'copies', 'Copies must be between 1 and 50.');
    }
    if (cards.isEmpty || totalCards > 500) {
      throw ArgumentError.value(totalCards, 'totalCards', 'A batch must contain 1..500 cards.');
    }
  }
}
