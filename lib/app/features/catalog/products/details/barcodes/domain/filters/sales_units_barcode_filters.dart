import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

abstract final class SalesUnitsBarcodeFilters {
  static List<ProductBarcodeVariant> applyRows({
    required Iterable<ProductBarcodeVariant> variants,
    required List<ProductBarcodeEntry> entries,
    required String localSearch,
    required SalesUnitsQuery query,
  }) {
    final rows = variants
        .where(
          (variant) => matches(
            variant: variant,
            entries: entries,
            localSearch: localSearch,
            query: query,
          ),
        )
        .toList();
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
          SalesUnitsSortKeys.missingFirst => _hasPrimary(
            a,
            entries,
          ).compareTo(_hasPrimary(b, entries)),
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

  static int _hasPrimary(
    ProductBarcodeVariant variant,
    List<ProductBarcodeEntry> entries,
  ) =>
      entries.any(
        (entry) =>
            entry.variantId == variant.id && entry.isActive && entry.isPrimary,
      )
      ? 1
      : 0;

  static bool hasActiveFilters(SalesUnitsQuery query) =>
      query.search.isNotEmpty ||
      query.colorKey != null ||
      query.sizeId != null ||
      query.status != SalesUnitsStatusFilter.all ||
      query.barcodePresence != SalesUnitsBarcodePresenceFilter.all ||
      query.barcodeSource != SalesUnitsBarcodeSourceFilter.all ||
      query.barcodeType != null;

  static bool matches({
    required ProductBarcodeVariant variant,
    required List<ProductBarcodeEntry> entries,
    required String localSearch,
    required SalesUnitsQuery query,
  }) {
    final searchParts = <String>[
      variant.sku,
      variant.colorName ?? '',
      variant.sizeName ?? '',
      for (final entry in entries)
        if (entry.variantId == variant.id) entry.barcode,
    ];
    bool matchesTerm(String term) => searchParts.any(
      (part) => part.toLowerCase().contains(term.toLowerCase()),
    );
    final local = localSearch.trim();
    final shared = query.search.trim();
    if (local.isNotEmpty && !matchesTerm(local)) return false;
    if (shared.isNotEmpty && !matchesTerm(shared)) return false;

    final colorKey = query.colorKey;
    if (colorKey != null) {
      final colorId = int.tryParse(colorKey.split(':').last);
      if (colorId != null && variant.productColorId != colorId) return false;
      if (colorId == null &&
          (variant.colorName ?? '').toLowerCase() != colorKey.toLowerCase()) {
        return false;
      }
    }
    if (query.sizeId != null && variant.sizeId != query.sizeId) return false;
    if (query.status == SalesUnitsStatusFilter.active && !variant.isActive) {
      return false;
    }
    if (query.status == SalesUnitsStatusFilter.inactive && variant.isActive) {
      return false;
    }

    final activeEntries = entries.where(
      (entry) => entry.variantId == variant.id && entry.isActive,
    );
    if (query.barcodePresence == SalesUnitsBarcodePresenceFilter.missingOnly &&
        activeEntries.any((entry) => entry.isPrimary)) {
      return false;
    }
    if (query.barcodeSource != SalesUnitsBarcodeSourceFilter.all) {
      final source =
          query.barcodeSource == SalesUnitsBarcodeSourceFilter.factory
          ? 'factory'
          : 'internal';
      if (!activeEntries.any((entry) => entry.source == source)) return false;
    }
    if (query.barcodeType != null &&
        !activeEntries.any((entry) => entry.barcodeType == query.barcodeType)) {
      return false;
    }
    return true;
  }
}
