import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'sales_units_row_key.dart';

/// Immutable, presentation-neutral reads shared by Sales Units calculations.
/// Adapters at the composition boundary map feature cubit states into these
/// records; the shared layer never imports another section's cubit.
class SalesUnitsVariantRead {
  const SalesUnitsVariantRead({
    this.id,
    this.tempId,
    this.productColorId,
    this.productColorTempId,
    this.sizeId,
    this.variantName = '',
    required this.sku,
    this.isActive = true,
  });

  final int? id;
  final String? tempId;
  final int? productColorId;
  final String? productColorTempId;
  final int? sizeId;
  final String variantName;
  final String sku;
  final bool isActive;

  bool get isPersisted => id != null;
  String get key => SalesUnitsRowKey.fromIdentity(id: id, draftId: tempId).value;
}

class SalesUnitsColorRead {
  const SalesUnitsColorRead({
    required this.key,
    required this.name,
    this.id,
    this.tempId,
  });

  final String key;
  final String name;
  final int? id;
  final String? tempId;
}

class SalesUnitsSizeRead {
  const SalesUnitsSizeRead({
    required this.id,
    required this.name,
    this.sortOrder = 0,
  });

  final int id;
  final String name;
  final int sortOrder;
}

class SalesUnitsVariantsRead {
  const SalesUnitsVariantsRead({
    this.rows = const [],
    this.colors = const [],
    this.sizes = const [],
  });

  final List<SalesUnitsVariantRead> rows;
  final List<SalesUnitsColorRead> colors;
  final List<SalesUnitsSizeRead> sizes;
}

class SalesUnitsBarcodeRead {
  const SalesUnitsBarcodeRead({
    required this.variantId,
    required this.barcode,
    required this.barcodeType,
    this.source = '',
    required this.isPrimary,
    required this.isActive,
  });

  final int variantId;
  final String barcode;
  final String barcodeType;
  final String source;
  final bool isPrimary;
  final bool isActive;
}

class SalesUnitsPricingRead {
  const SalesUnitsPricingRead({
    this.selectedPriceList,
    this.variants = const [],
    this.pricesByPriceList = const {},
    this.priceListLoadFailures = const {},
  });

  final ProductPricingPriceList? selectedPriceList;
  final List<ProductVariantPricing> variants;
  final Map<int, List<ProductVariantPricing>> pricesByPriceList;
  final Set<int> priceListLoadFailures;
}

/// Read contract consumed by the summary calculator. It deliberately exposes
/// data, not ProductPricingCubit or VariantsSectionCubit state.
class SalesUnitsSummaryRead {
  const SalesUnitsSummaryRead({
    this.priceLists = const [],
    this.pricesByPriceList = const {},
    this.priceListLoadFailures = const {},
    this.activePersistedVariantIds = const {},
    this.inactiveVariantsCount = 0,
    this.barcodeEntries = const [],
    this.activePricingRows = const [],
    this.variantsAvailable = true,
    this.barcodesAvailable = true,
    this.pricingAvailable = true,
  });

  final List<ProductPricingPriceList> priceLists;
  final Map<int, List<ProductVariantPricing>> pricesByPriceList;
  final Set<int> priceListLoadFailures;
  final Set<int> activePersistedVariantIds;
  final int inactiveVariantsCount;
  final List<SalesUnitsBarcodeRead> barcodeEntries;
  final List<ProductVariantPricing> activePricingRows;
  final bool variantsAvailable;
  final bool barcodesAvailable;
  final bool pricingAvailable;
}
