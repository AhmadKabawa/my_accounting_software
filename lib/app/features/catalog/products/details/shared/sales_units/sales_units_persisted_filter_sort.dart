import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_filter_sort_support.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_filter_sort.dart';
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
    Set<int> priceAlertVariantIds = const {},
  }) {
    final variantById = {
      for (final row in variantsState.rows)
        if (row.id != null) row.id!: row,
    };
    final sizeById = {for (final size in variantsState.sizes) size.id: size};
    final entriesByVariant = SalesUnitsFilterSortSupport.entriesByVariant(
      barcodeEntries,
    );
    final currentSelectedListId = pricingState.selectedPriceList?.id;
    final selectedListId = query.priceListIds.isEmpty
        ? currentSelectedListId
        : query.priceListIds.contains(currentSelectedListId)
        ? currentSelectedListId
        : query.priceListIds.first;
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
          ? SalesUnitsFilterSortSupport.matchColorKeyByName(
              row.colorName,
              variantsState.colors,
            )
          : SalesUnitsVariantFilterSort.colorKeyOfVariant(
              draft,
              variantsState.colors,
            );
      final sizeId =
          draft?.sizeId ??
          SalesUnitsFilterSortSupport.matchSizeIdByName(
            row.sizeName,
            variantsState.sizes,
          );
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
            priceAlertVariantIds: priceAlertVariantIds,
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
          entriesByVariant: entriesByVariant,
        ),
      ),
    );
    return filtered;
  }

  static int _comparePersistedField(
    ProductVariantPricing a,
    ProductVariantPricing b,
    String key, {
    required Map<int, SalesUnitsVariantRead> variantById,
    required Map<int, SalesUnitsSizeRead> sizeById,
    required Map<int, List<SalesUnitsBarcodeRead>> entriesByVariant,
  }) {
    switch (key) {
      case SalesUnitsSortKeys.color:
        final ca = a.colorName ?? '';
        final cb = b.colorName ?? '';
        return ca.toLowerCase().compareTo(cb.toLowerCase());
      case SalesUnitsSortKeys.size:
        final sa = sizeById[variantById[a.variantId]?.sizeId];
        final sb = sizeById[variantById[b.variantId]?.sizeId];
        final orderCmp = (sa?.sortOrder ?? 1 << 20).compareTo(
          sb?.sortOrder ?? 1 << 20,
        );
        if (orderCmp != 0) return orderCmp;
        return (a.sizeName ?? '').toLowerCase().compareTo(
          (b.sizeName ?? '').toLowerCase(),
        );
      case SalesUnitsSortKeys.sku:
        return a.sku.toLowerCase().compareTo(b.sku.toLowerCase());
      case SalesUnitsSortKeys.status:
        return (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1);
      case SalesUnitsSortKeys.price:
        return SalesUnitsFilterSortSupport.compareDecimal(
          a.effectivePrice,
          b.effectivePrice,
        );
      case SalesUnitsSortKeys.margin:
        return SalesUnitsFilterSortSupport.compareDecimal(
          a.profitMargin,
          b.profitMargin,
        );
      case SalesUnitsSortKeys.cost:
        return SalesUnitsFilterSortSupport.compareDecimal(
          a.averageCost ?? a.lastPurchaseCost,
          b.averageCost ?? b.lastPurchaseCost,
        );
      case SalesUnitsSortKeys.missingFirst:
        final ma =
            SalesUnitsBarcodeQuantityFilters.primaryBarcodeOf(
                  entriesByVariant[a.variantId] ?? const [],
                ) ==
                null
            ? 0
            : 1;
        final mb =
            SalesUnitsBarcodeQuantityFilters.primaryBarcodeOf(
                  entriesByVariant[b.variantId] ?? const [],
                ) ==
                null
            ? 0
            : 1;
        return ma.compareTo(mb);
      case SalesUnitsSortKeys.lowestFirst:
        return SalesUnitsFilterSortSupport.compareDecimal(
          a.quantityOnHand,
          b.quantityOnHand,
        );
      default:
        return 0;
    }
  }
}
