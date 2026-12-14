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

abstract final class SalesUnitsFilterSortSupport {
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
    final barcodesByVariant = barcodesByVariant(barcodeEntries);
    final q = query.search.trim().toLowerCase();

    final filtered = [
      for (final row in variantsState.rows)
        if (matchesCommon(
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
      (a, b) => compareBySorts(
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
    final barcodesByVariant = barcodesByVariant(barcodeEntries);
    final q = query.search.trim().toLowerCase();

    final filtered = [
      for (final row in variantsState.rows)
        if (matchesCommon(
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
      (a, b) => compareBySorts(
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
    final barcodesByVariant = barcodesByVariant(barcodeEntries);
    final q = query.search.trim().toLowerCase();

    final filtered = [
      for (final row in variantsState.rows)
        if (matchesCommon(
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
      (a, b) => compareBySorts(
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
    final entriesByVariant = entriesByVariant(barcodeEntries);
    final selectedListId =
        query.priceListId ?? pricingState.selectedPriceList?.id;
    final selectedListRows = {
      for (final row
          in (pricingState.pricesByPriceList[selectedListId] ??
              persistedVariants))
        row.variantId: row,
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
    final entriesByVariant = entriesByVariant(barcodeEntries);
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
          ? matchColorKeyByName(row.colorName, variantsState.colors)
          : colorKeyOfVariant(draft, variantsState.colors);
      final sizeId =
          draft?.sizeId ?? matchSizeIdByName(row.sizeName, variantsState.sizes);
      final entries = entriesByVariant[row.variantId] ?? const [];
      final barcodes = [for (final entry in entries) entry.barcode];

      if (!matchesCommon(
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
    final entriesByVariant = entriesByVariant(barcodeEntries);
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
          ? matchColorKeyByName(row.colorName, variantsState.colors)
          : colorKeyOfVariant(draft, variantsState.colors);
      final sizeId =
          draft?.sizeId ?? matchSizeIdByName(row.sizeName, variantsState.sizes);
      final entries = entriesByVariant[row.variantId] ?? const [];
      final barcodes = [for (final entry in entries) entry.barcode];

      if (!matchesCommon(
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

  static int _comparePersistedField(
    ProductVariantPricing a,
    ProductVariantPricing b,
    String key, {
    required Map<int, SalesUnitsVariantRead> variantById,
    required Map<int, SalesUnitsSizeRead> sizeById,
    required List<SalesUnitsColorRead> colors,
    required Map<String, String> colorNames,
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
        return compareDecimal(a.effectivePrice, b.effectivePrice);
      case SalesUnitsSortKeys.margin:
        return compareDecimal(a.profitMargin, b.profitMargin);
      case SalesUnitsSortKeys.cost:
        return compareDecimal(
          a.averageCost ?? a.lastPurchaseCost,
          b.averageCost ?? b.lastPurchaseCost,
        );
      case SalesUnitsSortKeys.missingFirst:
        final ma =
            SalesUnitsBarcodeQuantityFilters.primaryBarcodeOf(entriesByVariant[a.variantId] ?? const []) == null
            ? 0
            : 1;
        final mb =
            SalesUnitsBarcodeQuantityFilters.primaryBarcodeOf(entriesByVariant[b.variantId] ?? const []) == null
            ? 0
            : 1;
        return ma.compareTo(mb);
      case SalesUnitsSortKeys.lowestFirst:
        return compareDecimal(a.quantityOnHand, b.quantityOnHand);
      default:
        return 0;
    }
  }

  static int compareDecimal(String? a, String? b) {
    final da = Decimal.tryParse(a ?? '');
    final db = Decimal.tryParse(b ?? '');
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }
}
