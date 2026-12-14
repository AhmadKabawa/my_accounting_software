import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

abstract final class SalesUnitsFilterSort {
  static String? colorKeyOfVariant(
    VariantDraft row,
    List<VariantColorOption> colors,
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
    VariantDraft row,
    VariantsSectionState state,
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

  static List<VariantDraft> filterAndSortVariants({
    required VariantsSectionState variantsState,
    required List<ProductBarcodeEntry> barcodeEntries,
    required SalesUnitsQuery query,
  }) {
    final colorNames = {
      for (final color in variantsState.colors) color.key: color.name,
    };
    final sizeById = {
      for (final size in variantsState.sizes) size.id: size,
    };
    final barcodesByVariant = _barcodesByVariant(barcodeEntries);
    final q = query.search.trim().toLowerCase();

    final filtered = [
      for (final row in variantsState.rows)
        if (_matchesCommon(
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
      (a, b) => _compareBySorts(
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
    required VariantsSectionState variantsState,
    required ProductPricingState pricingState,
    required List<ProductBarcodeEntry> barcodeEntries,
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
    final entriesByVariant = _entriesByVariant(barcodeEntries);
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
          ? _matchColorKeyByName(row.colorName, variantsState.colors)
          : colorKeyOfVariant(draft, variantsState.colors);
      final sizeId =
          draft?.sizeId ?? _matchSizeIdByName(row.sizeName, variantsState.sizes);
      final entries = entriesByVariant[row.variantId] ?? const [];
      final barcodes = [for (final entry in entries) entry.barcode];

      if (!_matchesCommon(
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
          !_matchesPriceFilters(
            row,
            pricingState: pricingState,
            query: query,
            canViewCosts: canViewCosts,
          )) {
        continue;
      }
      if (tab == SalesUnitsTab.barcode &&
          !_matchesBarcodeFilters(entries, query)) {
        continue;
      }
      if (tab == SalesUnitsTab.quantity &&
          !_matchesQuantityFilters(row, query)) {
        continue;
      }

      filtered.add(row);
    }

    filtered.sort(
      (a, b) => _compareBySorts(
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
  }) {
    if (selectedKeys.isEmpty) return 0;
    final visible = visibleKeys.toSet();
    var hidden = 0;
    for (final key in selectedKeys) {
      if (!visible.contains(key)) hidden++;
    }
    return hidden;
  }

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

  static ProductBarcodeEntry? primaryBarcodeOf(
    List<ProductBarcodeEntry> entries,
  ) {
    for (final entry in entries) {
      if (entry.isActive && entry.isPrimary) return entry;
    }
    return null;
  }

  static bool _matchesVariantFilters(
    VariantDraft row,
    VariantsSectionState state,
    SalesUnitsQuery query,
  ) {
    switch (query.variantRecord) {
      case SalesUnitsVariantRecordFilter.all:
        break;
      case SalesUnitsVariantRecordFilter.draft:
        if (row.isPersisted) return false;
      case SalesUnitsVariantRecordFilter.saved:
        if (!row.isPersisted) return false;
    }
    if (query.brokenReferenceOnly && !hasBrokenColorOrSize(row, state)) {
      return false;
    }
    return true;
  }

  static bool _matchesPriceFilters(
    ProductVariantPricing row, {
    required ProductPricingState pricingState,
    required SalesUnitsQuery query,
    required bool canViewCosts,
  }) {
    final source = row.priceSource.toUpperCase();
    switch (query.priceSource) {
      case SalesUnitsPriceSourceFilter.all:
        break;
      case SalesUnitsPriceSourceFilter.manual:
        if (source != 'MANUAL') return false;
      case SalesUnitsPriceSourceFilter.rule:
        if (source != 'RULE' && source != 'AUTOMATIC') return false;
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

  static bool _matchesBarcodeFilters(
    List<ProductBarcodeEntry> entries,
    SalesUnitsQuery query,
  ) {
    final active = entries.where((e) => e.isActive).toList(growable: false);
    if (query.barcodePresence == SalesUnitsBarcodePresenceFilter.missingOnly &&
        primaryBarcodeOf(active) != null) {
      return false;
    }
    switch (query.barcodeSource) {
      case SalesUnitsBarcodeSourceFilter.all:
        break;
      case SalesUnitsBarcodeSourceFilter.factory:
        if (!active.any((e) => e.source == 'factory')) return false;
      case SalesUnitsBarcodeSourceFilter.internal:
        if (!active.any((e) => e.source == 'internal')) return false;
    }
    final type = query.barcodeType;
    if (type != null &&
        !active.any((e) => e.barcodeType.toUpperCase() == type.toUpperCase())) {
      return false;
    }
    return true;
  }

  static bool _matchesQuantityFilters(
    ProductVariantPricing row,
    SalesUnitsQuery query,
  ) {
    final qty = Decimal.tryParse(row.quantityOnHand ?? '');
    switch (query.quantity) {
      case SalesUnitsQuantityFilter.all:
        return true;
      case SalesUnitsQuantityFilter.outOfStock:
        return qty == null || qty <= Decimal.zero;
      case SalesUnitsQuantityFilter.inStock:
        return qty != null && qty > Decimal.zero;
    }
  }

  static bool _matchesCommon({
    required String q,
    required String? colorKey,
    required String colorName,
    required int? sizeId,
    required String sizeName,
    required String sku,
    required String variantName,
    required List<String> barcodes,
    required bool isActive,
    required SalesUnitsQuery query,
  }) {
    if (query.colorKey != null && colorKey != query.colorKey) return false;
    if (query.sizeId != null && sizeId != query.sizeId) return false;
    switch (query.status) {
      case SalesUnitsStatusFilter.all:
        break;
      case SalesUnitsStatusFilter.active:
        if (!isActive) return false;
      case SalesUnitsStatusFilter.inactive:
        if (isActive) return false;
    }
    if (q.isEmpty) return true;
    return colorName.toLowerCase().contains(q) ||
        sizeName.toLowerCase().contains(q) ||
        sku.toLowerCase().contains(q) ||
        variantName.toLowerCase().contains(q) ||
        barcodes.any((code) => code.toLowerCase().contains(q));
  }

  static int _compareBySorts(
    List<FilterBarSort> sorts,
    int Function(FilterBarSort sort) compare,
  ) {
    for (final sort in sorts) {
      final raw = compare(sort);
      if (raw != 0) return sort.ascending ? raw : -raw;
    }
    return 0;
  }

  static int _compareVariantField(
    VariantDraft a,
    VariantDraft b,
    String key,
    VariantsSectionState state,
    Map<String, String> colorNames,
    Map<int, VariantSizeOption> sizeById,
  ) {
    switch (key) {
      case SalesUnitsSortKeys.draftsFirst:
        return (a.isPersisted ? 1 : 0).compareTo(b.isPersisted ? 1 : 0);
      case SalesUnitsSortKeys.color:
        final ca = colorNames[colorKeyOfVariant(a, state.colors)] ?? '';
        final cb = colorNames[colorKeyOfVariant(b, state.colors)] ?? '';
        return ca.toLowerCase().compareTo(cb.toLowerCase());
      case SalesUnitsSortKeys.size:
        final sa = sizeById[a.sizeId];
        final sb = sizeById[b.sizeId];
        final orderCmp = (sa?.sortOrder ?? 1 << 20).compareTo(
          sb?.sortOrder ?? 1 << 20,
        );
        if (orderCmp != 0) return orderCmp;
        return (sa?.name ?? '').toLowerCase().compareTo(
          (sb?.name ?? '').toLowerCase(),
        );
      case SalesUnitsSortKeys.sku:
        return a.sku.toLowerCase().compareTo(b.sku.toLowerCase());
      case SalesUnitsSortKeys.status:
        return (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1);
      default:
        return 0;
    }
  }

  static int _comparePersistedField(
    ProductVariantPricing a,
    ProductVariantPricing b,
    String key, {
    required Map<int, VariantDraft> variantById,
    required Map<int, VariantSizeOption> sizeById,
    required List<VariantColorOption> colors,
    required Map<String, String> colorNames,
    required Map<int, List<ProductBarcodeEntry>> entriesByVariant,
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
        return _compareDecimal(a.effectivePrice, b.effectivePrice);
      case SalesUnitsSortKeys.margin:
        return _compareDecimal(a.profitMargin, b.profitMargin);
      case SalesUnitsSortKeys.cost:
        return _compareDecimal(
          a.averageCost ?? a.lastPurchaseCost,
          b.averageCost ?? b.lastPurchaseCost,
        );
      case SalesUnitsSortKeys.missingFirst:
        final ma =
            primaryBarcodeOf(entriesByVariant[a.variantId] ?? const []) == null
            ? 0
            : 1;
        final mb =
            primaryBarcodeOf(entriesByVariant[b.variantId] ?? const []) == null
            ? 0
            : 1;
        return ma.compareTo(mb);
      case SalesUnitsSortKeys.lowestFirst:
        return _compareDecimal(a.quantityOnHand, b.quantityOnHand);
      default:
        return 0;
    }
  }

  static int _compareDecimal(String? a, String? b) {
    final da = Decimal.tryParse(a ?? '');
    final db = Decimal.tryParse(b ?? '');
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }

  static Map<int, List<String>> _barcodesByVariant(
    List<ProductBarcodeEntry> entries,
  ) {
    final map = <int, List<String>>{};
    for (final entry in entries) {
      if (!entry.isActive || entry.barcode.trim().isEmpty) continue;
      map.putIfAbsent(entry.variantId, () => []).add(entry.barcode);
    }
    return map;
  }

  static Map<int, List<ProductBarcodeEntry>> _entriesByVariant(
    List<ProductBarcodeEntry> entries,
  ) {
    final map = <int, List<ProductBarcodeEntry>>{};
    for (final entry in entries) {
      map.putIfAbsent(entry.variantId, () => []).add(entry);
    }
    return map;
  }

  static String? _matchColorKeyByName(
    String? name,
    List<VariantColorOption> colors,
  ) {
    if (name == null) return null;
    for (final color in colors) {
      if (color.name == name) return color.key;
    }
    return null;
  }

  static int? _matchSizeIdByName(
    String? name,
    List<VariantSizeOption> sizes,
  ) {
    if (name == null) return null;
    for (final size in sizes) {
      if (size.name == name) return size.id;
    }
    return null;
  }
}
