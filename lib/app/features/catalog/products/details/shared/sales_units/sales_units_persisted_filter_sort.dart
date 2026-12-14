import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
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
  }
}
