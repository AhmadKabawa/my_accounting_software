import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_filter_sort.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_persisted_filter_sort.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_barcode_quantity_filters.dart';

abstract final class SalesUnitsFilterSort {
  static String? colorKeyOfVariant(
    SalesUnitsVariantRead row,
    List<SalesUnitsColorRead> colors,
  ) => SalesUnitsVariantFilterSort.colorKeyOfVariant(row, colors);

  static bool hasBrokenColorOrSize(
    SalesUnitsVariantRead row,
    SalesUnitsVariantsRead state,
  ) => SalesUnitsVariantFilterSort.hasBrokenColorOrSize(row, state);

  static List<SalesUnitsVariantRead> filterAndSortVariants({
    required SalesUnitsVariantsRead variantsState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
  }) => SalesUnitsVariantFilterSort.filterAndSortVariants(
    variantsState: variantsState,
    barcodeEntries: barcodeEntries,
    query: query,
  );

  static List<ProductVariantPricing> filterAndSortPersistedRows({
    required SalesUnitsTab tab,
    required List<ProductVariantPricing> persistedVariants,
    required SalesUnitsVariantsRead variantsState,
    required SalesUnitsPricingRead pricingState,
    required List<SalesUnitsBarcodeRead> barcodeEntries,
    required SalesUnitsQuery query,
    required bool canViewCosts,
    Set<int> priceAlertVariantIds = const {},
  }) => SalesUnitsPersistedFilterSort.filterAndSortPersistedRows(
    tab: tab,
    persistedVariants: persistedVariants,
    variantsState: variantsState,
    pricingState: pricingState,
    barcodeEntries: barcodeEntries,
    query: query,
    canViewCosts: canViewCosts,
    priceAlertVariantIds: priceAlertVariantIds,
  );

  static int hiddenSelectedCount({
    required Set<String> selectedKeys,
    required Iterable<String> visibleKeys,
  }) {
    final visible = visibleKeys.toSet();
    return selectedKeys.where((key) => !visible.contains(key)).length;
  }

  static bool hasNoPrice(ProductVariantPricing row) =>
      SalesUnitsPriceFilters.hasNoPrice(row);
  static bool hasNoRate(ProductVariantPricing row) =>
      SalesUnitsPriceFilters.hasNoRate(row);
  static bool isBelowCost(ProductVariantPricing row) =>
      SalesUnitsPriceFilters.isBelowCost(row);
  static bool hasMissingCost(ProductVariantPricing row) =>
      SalesUnitsPriceFilters.hasMissingCost(row);
  static SalesUnitsBarcodeRead? primaryBarcodeOf(
    List<SalesUnitsBarcodeRead> entries,
  ) => SalesUnitsBarcodeQuantityFilters.primaryBarcodeOf(entries);
}
