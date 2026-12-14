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

abstract final class SalesUnitsPersistedFilterSort {
  static List<ProductVariantPricing> filterAndSortPersistedRows({
    required SalesUnitsTab tab,
    required List<ProductVariantPricing> persistedVariants,
    required SalesUnitsVariantsRead variantsState,
    required SalesUnitsPricingRead pricingState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
    required bool canViewCosts,
  }

  static List<ProductVariantPricing> filterAndSortPersistedRows({
    required SalesUnitsTab tab,
    required List<ProductVariantPricing> persistedVariants,
    required SalesUnitsVariantsRead variantsState,
    required SalesUnitsPricingRead pricingState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
    required bool canViewCosts,
  }) {
    final variantById = {
      for (final row in variantsState.rows)
        if (row.id != null) row.id!: row,
    };
    final colorNames = {
      for (final color in variantsState.colors) color.key: color.name,
    };
    final sizeById = {
      for (final size in variantsState.sizes) size.id: size,
    };
    final entriesByVariant = SalesUnitsFilterSortSupport.entriesByVariant(barcodeEntries);
    final selectedListId =
        query.priceListId ?? pricingState.selectedPriceList?.id;
    final selectedListRows = {
      for (final row
          in (pricingState.pricesByPriceList[selectedListId] ??
              persistedVariants))
        row.variantId: row,
    };
    final q = query.search.trim().toLowerCase();

    final filtered = <ProductVariantPricing>[];
    for (final baseRow in persistedVariants) {
      final row = selectedListRows[baseRow.variantId] ?? baseRow;
      final draft = variantById[row.variantId];
      final colorKey = draft == null
          ? SalesUnitsFilterSortSupport.matchColorKeyByName(row.colorName, variantsState.colors)
          : SalesUnitsVariantFilterSort.colorKeyOfVariant(draft, variantsState.colors);
      final sizeId =
          draft?.sizeId ?? SalesUnitsFilterSortSupport.matchSizeIdByName(row.sizeName, variantsState.sizes);
      final entries = entriesByVariant[row.variantId] ?? const [];
      final barcodes = [for (final entry in entries) entry.barcode];

      if (!SalesUnitsFilterSortSupport.matchesCommon(
        q: q,
        colorKey: colorKey,
        colorName: row.colorName ?? '',
        sizeId: sizeId,
        sizeName: row.sizeName ?? '',
        sku: row.sku,
        variantName: draft?.variantName ?? '',
        barcodes: barcodes,
        isActive: row.isActive,
        query: query,
      )) {
        continue;
      }

      if (tab == SalesUnitsTab.price &&
          !SalesUnitsPriceFilters.matches(
            row,
            query: query,
            canViewCosts: canViewCosts,
          )) {
        continue;
      }
      if (tab == SalesUnitsTab.barcode &&
          !SalesUnitsBarcodeQuantityFilters.matchesBarcode(entries, query)) {
        continue;
      }
      if (tab == SalesUnitsTab.quantity &&
          !SalesUnitsBarcodeQuantityFilters.matchesQuantity(row, query)) {
        continue;
      }

      filtered.add(row);
    }

    filtered.sort(
      (a, b) => SalesUnitsFilterSortSupport.compareBySorts(
        query.sorts,
        (sort) => _comparePersistedField(
          a,
          b,
          sort.key,
          variantById: variantById,
          sizeById: sizeById,
          colors: variantsState.colors,
          colorNames: colorNames,
          entriesByVariant: entriesByVariant,
        ),
      ),
    );
    return filtered;
  }

  static int hiddenSelectedCount({
    required Set<String> selectedKeys,
    required Iterable<String> visibleKeys,
  }
}
