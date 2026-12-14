import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_filter_sort_support.dart';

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

  static bool _matchesVariantFilters(
    SalesUnitsVariantRead row,
    SalesUnitsVariantsRead state,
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

  static int _compareVariantField(
    SalesUnitsVariantRead a,
    SalesUnitsVariantRead b,
    String key,
    SalesUnitsVariantsRead state,
    Map<String, String> colorNames,
    Map<int, SalesUnitsSizeRead> sizeById,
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
}
