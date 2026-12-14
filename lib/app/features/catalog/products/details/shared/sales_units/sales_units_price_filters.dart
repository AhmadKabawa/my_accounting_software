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
  }) {
    final search = query.search.trim().toLowerCase();
    return rows.where((row) {
      if (search.isNotEmpty) {
        final values = [
          row.sku,
          row.colorName ?? '',
          row.sizeName ?? '',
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
    }).toList(growable: false);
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
