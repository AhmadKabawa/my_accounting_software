final class ProductPrintSelection {
  ProductPrintSelection({
    Iterable<int> priceListIds = const [],
    Iterable<int> currencyIds = const [],
    this.colorMode = ProductPrintColorMode.name,
    this.materialMode = ProductPrintComponentMode.names,
    this.sizeMode = ProductPrintSizeMode.name,
  }) : priceListIds = List.unmodifiable(
         priceListIds.where((id) => id > 0).toSet().take(5),
       ),
       currencyIds = List.unmodifiable(
         currencyIds.where((id) => id > 0).toSet().take(4),
       );

  final List<int> priceListIds;
  final List<int> currencyIds;
  final ProductPrintColorMode colorMode;
  final ProductPrintComponentMode materialMode;
  final ProductPrintSizeMode sizeMode;

  ProductPrintSelection withoutPrices() => ProductPrintSelection(
    colorMode: colorMode,
    materialMode: materialMode,
    sizeMode: sizeMode,
  );
}

enum ProductPrintColorMode { name, parts, partsWithPercentages }

enum ProductPrintComponentMode { names, namesWithPercentages }

enum ProductPrintSizeMode { name, code }
