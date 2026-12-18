import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';

abstract final class SalesUnitsBarcodeQuantityFilters {
  static SalesUnitsBarcodeRead? primaryBarcodeOf(
    List<SalesUnitsBarcodeRead> entries,
  ) {
    for (final entry in entries) {
      if (entry.isActive && entry.isPrimary) return entry;
    }
    return null;
  }

  static bool matchesBarcode(
    List<SalesUnitsBarcodeRead> entries,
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
        break;
      case SalesUnitsBarcodeSourceFilter.internal:
        if (!active.any((e) => e.source == 'internal')) return false;
        break;
    }
    final type = query.barcodeType;
    if (type != null &&
        !active.any((e) => e.barcodeType.toUpperCase() == type.toUpperCase())) {
      return false;
    }
    return true;
  }

  static bool matchesQuantity(
    ProductVariantPricing row,
    SalesUnitsQuery query,
  ) {
    final qty = Decimal.tryParse(row.quantityOnHand ?? '');
    switch (query.quantity) {
      case SalesUnitsQuantityFilter.all:
        return true;
      case SalesUnitsQuantityFilter.outOfStock:
        return qty != null && qty <= Decimal.zero;
      case SalesUnitsQuantityFilter.inStock:
        return qty != null && qty > Decimal.zero;
    }
  }
}
