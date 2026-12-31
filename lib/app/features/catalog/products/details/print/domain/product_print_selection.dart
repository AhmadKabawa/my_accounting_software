final class ProductPrintSelection {
  ProductPrintSelection({
    Iterable<int> priceListIds = const [],
    Iterable<int> currencyIds = const [],
    this.branchId,
    this.previousListId,
    this.colorMode = ProductPrintColorMode.name,
    this.materialMode = ProductPrintComponentMode.names,
    this.sizeMode = ProductPrintSizeMode.name,
  }) : priceListIds = List.unmodifiable(
         priceListIds.where((id) => id > 0).toSet().take(5),
       ),
       currencyIds = List.unmodifiable(
         currencyIds.where((id) => id > 0).toSet().take(4),
       );

  final int? previousListId;
  bool get comparing => priceListIds.length == 2 &&
      currencyIds.length == 1 && priceListIds.contains(previousListId);

  final int? branchId;
  final List<int> priceListIds;
  final List<int> currencyIds;
  final ProductPrintColorMode colorMode;
  final ProductPrintComponentMode materialMode;
  final ProductPrintSizeMode sizeMode;

  ProductPrintSelection forBranch(int? id) => ProductPrintSelection(
    branchId: id,
    previousListId: previousListId,
    priceListIds: priceListIds,
    currencyIds: currencyIds,
    colorMode: colorMode,
    materialMode: materialMode,
    sizeMode: sizeMode,
  );

  ProductPrintSelection withCurrencies(Iterable<int> ids) => ProductPrintSelection(
    previousListId: previousListId,
    priceListIds: priceListIds, currencyIds: ids, branchId: branchId,
    colorMode: colorMode, materialMode: materialMode, sizeMode: sizeMode,
  );

  ProductPrintSelection withoutPrices() => ProductPrintSelection(
    colorMode: colorMode,
    materialMode: materialMode,
    sizeMode: sizeMode,
  );
}

enum ProductPrintColorMode { name, parts, partsWithPercentages }

enum ProductPrintComponentMode { names, namesWithPercentages }

enum ProductPrintSizeMode { name, code }
