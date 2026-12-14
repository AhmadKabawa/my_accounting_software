import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

abstract final class SalesUnitsPriceFilters {
  static bool hasNoPrice(ProductVariantPricing row) {
    final source = row.priceSource.toUpperCase();
    return source == 'NONE' ||
        source == 'NO_PRICE' ||
        (row.effectivePrice == null && source != 'NO_RATE');
  }

  static bool hasNoRate(ProductVariantPricing row) =>
      row.priceSource.toUpperCase() == 'NO_RATE';

  static bool isBelowCost(ProductVariantPricing row) =>
      row.profitMargin != null &&
      (num.tryParse(row.profitMargin!) ?? 0) < 0;

  static bool hasMissingCost(ProductVariantPricing row) =>
      row.averageCost == null && row.lastPurchaseCost == null;

  static List<ProductVariantPricing> applyRows(
    Iterable<ProductVariantPricing> rows, {
    required SalesUnitsQuery query,
    required bool canViewCosts,
    Iterable<ProductDetailsBarcode> barcodes = const [],
    String? Function(int variantId)? variantNameFor,
    int? Function(int variantId)? sizeSortOrderFor,
  }) {
    final search = query.search.trim().toLowerCase();
    final filtered = rows.where((row) {
      if (query.colorName != null &&
          (row.colorName ?? '').toLowerCase() !=
              query.colorName!.toLowerCase()) {
        return false;
      }
      if (query.sizeName != null &&
          (row.sizeName ?? '').toLowerCase() !=
              query.sizeName!.toLowerCase()) {
        return false;
      }
      if (search.isNotEmpty) {
        final values = [
          row.sku,
          row.colorName ?? '',
          row.sizeName ?? '',
          variantNameFor?.call(row.variantId) ?? '',
          for (final barcode in barcodes)
            if (barcode.variantId == row.variantId && barcode.isActive)
              barcode.barcode,
        ];
        if (!values.any((value) => value.toLowerCase().contains(search))) {
          return false;
        }
      }
      if (query.status == SalesUnitsStatusFilter.active && !row.isActive) {
        return false;
      }
      if (query.status == SalesUnitsStatusFilter.inactive && row.isActive) {
        return false;
      }
      return matches(row, query: query, canViewCosts: canViewCosts);
    }).toList();
    filtered.sort((a, b) {
      for (final sort in query.sorts) {
        final comparison = switch (sort.key) {
          SalesUnitsSortKeys.color =>
            (a.colorName ?? '').toLowerCase().compareTo(
              (b.colorName ?? '').toLowerCase(),
            ),
          SalesUnitsSortKeys.size => _compareSize(
            a,
            b,
            sizeSortOrderFor,
          ),
          SalesUnitsSortKeys.sku =>
            a.sku.toLowerCase().compareTo(b.sku.toLowerCase()),
          SalesUnitsSortKeys.status =>
            (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1),
          SalesUnitsSortKeys.price =>
            _compareDecimal(a.effectivePrice, b.effectivePrice),
          SalesUnitsSortKeys.margin =>
            _compareDecimal(a.profitMargin, b.profitMargin),
          SalesUnitsSortKeys.cost =>
            _compareDecimal(a.averageCost ?? a.lastPurchaseCost,
                b.averageCost ?? b.lastPurchaseCost),
          _ => 0,
        };
        if (comparison != 0) {
          return sort.ascending ? comparison : -comparison;
        }
      }
      return 0;
    });
    return filtered;
  }

  static int _compareSize(
    ProductVariantPricing a,
    ProductVariantPricing b,
    int? Function(int variantId)? sizeSortOrderFor,
  ) {
    final aOrder = sizeSortOrderFor?.call(a.variantId);
    final bOrder = sizeSortOrderFor?.call(b.variantId);
    if (aOrder != null && bOrder != null) {
      final order = aOrder.compareTo(bOrder);
      if (order != 0) return order;
    }
    return (a.sizeName ?? '').toLowerCase().compareTo(
      (b.sizeName ?? '').toLowerCase(),
    );
  }

  static int _compareDecimal(String? a, String? b) {
    final left = Decimal.tryParse(a ?? '');
    final right = Decimal.tryParse(b ?? '');
    if (left == null && right == null) return 0;
    if (left == null) return 1;
    if (right == null) return -1;
    return left.compareTo(right);
  }

  static bool matches(
    ProductVariantPricing row, {
    required SalesUnitsQuery query,
    required bool canViewCosts,
  }) {
    final source = row.priceSource.toUpperCase();
    switch (query.priceSource) {
      case SalesUnitsPriceSourceFilter.all:
        break;
      case SalesUnitsPriceSourceFilter.manual:
        if (source != 'MANUAL') return false;
        break;
      case SalesUnitsPriceSourceFilter.rule:
        if (source != 'RULE' && source != 'AUTOMATIC') return false;
        break;
    }
    switch (query.priceIssue) {
      case SalesUnitsPriceIssueFilter.all:
        return true;
      case SalesUnitsPriceIssueFilter.missingPrice:
        return hasNoPrice(row);
      case SalesUnitsPriceIssueFilter.noRate:
        return hasNoRate(row);
      case SalesUnitsPriceIssueFilter.belowCost:
        return canViewCosts && isBelowCost(row);
      case SalesUnitsPriceIssueFilter.missingCost:
        return canViewCosts && hasMissingCost(row);
    }
  }
}
