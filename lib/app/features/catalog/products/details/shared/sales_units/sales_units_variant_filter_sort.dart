import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_filter_sort_support.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_filter_sort.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_persisted_filter_sort.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_barcode_quantity_filters.dart';

abstract final class SalesUnitsVariantFilterSort {
  static String? colorKeyOfVariant(
    SalesUnitsVariantRead row,
    List<SalesUnitsColorRead> colors,
  ) {
    for (final color in colors) {
      if (row.productColorId != null && color.id == row.productColorId) {
        return color.key;
      }
      if (row.productColorTempId != null &&
          color.tempId == row.productColorTempId) {
        return color.key;
      }
    }
    return null;
  }

  static bool hasBrokenColorOrSize(
    SalesUnitsVariantRead row,
    SalesUnitsVariantsRead state,
  ) {
    final hasColor =
        row.productColorId != null || row.productColorTempId != null;
    if (hasColor && colorKeyOfVariant(row, state.colors) == null) {
      return true;
    }
    if (row.sizeId != null &&
        !state.sizes.any((size) => size.id == row.sizeId)) {
      return true;
    }
    return false;
  }

  static List<SalesUnitsVariantRead> filterAndSortVariants({
    required SalesUnitsVariantsRead variantsState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
  }

  static List<SalesUnitsVariantRead> filterAndSortVariants({
    required SalesUnitsVariantsRead variantsState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
  }) {
    final colorNames = {
      for (final color in variantsState.colors) color.key: color.name,
    };
    final sizeById = {
      for (final size in variantsState.sizes) size.id: size,
    };
    final barcodesByVariant = SalesUnitsFilterSortSupport.barcodesByVariant(barcodeEntries);
    final q = query.search.trim().toLowerCase();

    final filtered = [
      for (final row in variantsState.rows)
        if (SalesUnitsFilterSortSupport.matchesCommon(
              q: q,
              colorKey: colorKeyOfVariant(row, variantsState.colors),
              colorName:
                  colorNames[colorKeyOfVariant(row, variantsState.colors)] ??
                  '',
              sizeId: row.sizeId,
              sizeName: sizeById[row.sizeId]?.name ?? '',
              sku: row.sku,
              variantName: row.variantName,
              barcodes: row.id == null
                  ? const []
                  : (barcodesByVariant[row.id!] ?? const []),
              isActive: row.isActive,
              query: query,
            ) &&
            _matchesVariantFilters(row, variantsState, query))
          row,
    ];

    filtered.sort(
      (a, b) => SalesUnitsFilterSortSupport.compareBySorts(
        query.sorts,
        (sort) => _compareVariantField(
          a,
          b,
          sort.key,
          variantsState,
          colorNames,
          sizeById,
        ),
      ),
    );
    return filtered;
  }

  static List<ProductVariantPricing> filterAndSortPersistedRows({
    required SalesUnitsTab tab,
    required List<ProductVariantPricing> persistedVariants,
    required SalesUnitsVariantsRead variantsState,
    required SalesUnitsPricingRead pricingState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
    required bool canViewCosts,
  }

  static List<SalesUnitsVariantRead> filterAndSortVariants({
    required SalesUnitsVariantsRead variantsState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
  }) {
    final colorNames = {
      for (final color in variantsState.colors) color.key: color.name,
    };
    final sizeById = {
      for (final size in variantsState.sizes) size.id: size,
    };
    final barcodesByVariant = SalesUnitsFilterSortSupport.barcodesByVariant(barcodeEntries);
    final q = query.search.trim().toLowerCase();

    final filtered = [
      for (final row in variantsState.rows)
        if (SalesUnitsFilterSortSupport.matchesCommon(
              q: q,
              colorKey: colorKeyOfVariant(row, variantsState.colors),
              colorName:
                  colorNames[colorKeyOfVariant(row, variantsState.colors)] ??
                  '',
              sizeId: row.sizeId,
              sizeName: sizeById[row.sizeId]?.name ?? '',
              sku: row.sku,
              variantName: row.variantName,
              barcodes: row.id == null
                  ? const []
                  : (barcodesByVariant[row.id!] ?? const []),
              isActive: row.isActive,
              query: query,
            ) &&
            _matchesVariantFilters(row, variantsState, query))
          row,
    ];

    filtered.sort(
      (a, b) => SalesUnitsFilterSortSupport.compareBySorts(
        query.sorts,
        (sort) => _compareVariantField(
          a,
          b,
          sort.key,
          variantsState,
          colorNames,
          sizeById,
        ),
      ),
    );
    return filtered;
  }

  static List<ProductVariantPricing> filterAndSortPersistedRows({
    required SalesUnitsTab tab,
    required List<ProductVariantPricing> persistedVariants,
    required SalesUnitsVariantsRead variantsState,
    required SalesUnitsPricingRead pricingState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
    required bool canViewCosts,
  }
}
