import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

abstract final class SalesUnitsQuantityFilters {
  static int _compareQuantity(String? a, String? b) {
    final left = Decimal.tryParse(a ?? '');
    final right = Decimal.tryParse(b ?? '');
    if (left == null && right == null) return 0;
    if (left == null) return 1;
    if (right == null) return -1;
    return left.compareTo(right);
  }

  static List<ProductVariantPricing> applyRows(
    Iterable<ProductVariantPricing> source, {
    required SalesUnitsQuery query,
    required Map<String, String> colorNamesByKey,
    required Map<int, String> sizeNamesById,
  }) {
    final search = query.search.trim().toLowerCase();
    final rows = source.where((row) {
      final searchable =
          '${row.colorName ?? ''} ${row.sizeName ?? ''} ${row.sku}'
              .toLowerCase();
      if (!searchable.contains(search)) return false;
      if (query.colorKey != null &&
          row.colorName != colorNamesByKey[query.colorKey]) {
        return false;
      }
      if (query.sizeId != null && row.sizeName != sizeNamesById[query.sizeId]) {
        return false;
      }
      if (query.status == SalesUnitsStatusFilter.active && !row.isActive) {
        return false;
      }
      if (query.status == SalesUnitsStatusFilter.inactive && row.isActive) {
        return false;
      }
      final quantity = Decimal.tryParse(row.quantityOnHand ?? '');
      if (query.quantity == SalesUnitsQuantityFilter.outOfStock &&
          (quantity == null || quantity > Decimal.zero)) {
        return false;
      }
      if (query.quantity == SalesUnitsQuantityFilter.inStock &&
          (quantity == null || quantity <= Decimal.zero)) {
        return false;
      }
      return true;
    }).toList();
    rows.sort((a, b) {
      for (final sort in query.sorts) {
        final comparison = switch (sort.key) {
          SalesUnitsSortKeys.color =>
            (a.colorName ?? '').toLowerCase().compareTo(
              (b.colorName ?? '').toLowerCase(),
            ),
          SalesUnitsSortKeys.size => (a.sizeName ?? '').toLowerCase().compareTo(
            (b.sizeName ?? '').toLowerCase(),
          ),
          SalesUnitsSortKeys.sku => a.sku.toLowerCase().compareTo(
            b.sku.toLowerCase(),
          ),
          SalesUnitsSortKeys.status => (a.isActive ? 0 : 1).compareTo(
            b.isActive ? 0 : 1,
          ),
          SalesUnitsSortKeys.lowestFirst => _compareQuantity(
            a.quantityOnHand,
            b.quantityOnHand,
          ),
          _ => 0,
        };
        if (comparison != 0) {
          return sort.ascending ? comparison : -comparison;
        }
      }
      return 0;
    });
    return rows;
  }
}
