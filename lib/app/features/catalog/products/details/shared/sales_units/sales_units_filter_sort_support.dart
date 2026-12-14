import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

abstract final class SalesUnitsFilterSortSupport {
  static bool matchesCommon({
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
        break;
      case SalesUnitsStatusFilter.inactive:
        if (isActive) return false;
        break;
    }
    if (q.isEmpty) return true;
    return colorName.toLowerCase().contains(q) ||
        sizeName.toLowerCase().contains(q) ||
        sku.toLowerCase().contains(q) ||
        variantName.toLowerCase().contains(q) ||
        barcodes.any((code) => code.toLowerCase().contains(q));
  }

  static int compareBySorts(
    List<FilterBarSort> sorts,
    int Function(FilterBarSort sort) compare,
  ) {
    for (final sort in sorts) {
      final raw = compare(sort);
      if (raw != 0) return sort.ascending ? raw : -raw;
    }
    return 0;
  }

  static Map<int, List<String>> barcodesByVariant(
    List<SalesUnitsBarcodeRead> entries,
  ) {
    final map = <int, List<String>>{};
    for (final entry in entries) {
      if (!entry.isActive || entry.barcode.trim().isEmpty) continue;
      map.putIfAbsent(entry.variantId, () => []).add(entry.barcode);
    }
    return map;
  }

  static Map<int, List<SalesUnitsBarcodeRead>> entriesByVariant(
    List<SalesUnitsBarcodeRead> entries,
  ) {
    final map = <int, List<SalesUnitsBarcodeRead>>{};
    for (final entry in entries) {
      map.putIfAbsent(entry.variantId, () => []).add(entry);
    }
    return map;
  }

  static String? matchColorKeyByName(
    String? name,
    List<SalesUnitsColorRead> colors,
  ) {
    if (name == null) return null;
    for (final color in colors) {
      if (color.name == name) return color.key;
    }
    return null;
  }

  static int? matchSizeIdByName(
    String? name,
    List<SalesUnitsSizeRead> sizes,
  ) {
    if (name == null) return null;
    for (final size in sizes) {
      if (size.name == name) return size.id;
    }
    return null;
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
