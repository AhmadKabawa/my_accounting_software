import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

abstract final class SalesUnitsBarcodeFilters {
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
    String? Function(int variantId)? variantNameFor,
  }) {
    final searchParts = <String>[
      variant.sku,
      variantNameFor?.call(variant.id) ?? '',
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
      final source = query.barcodeSource == SalesUnitsBarcodeSourceFilter.factory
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
