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
    this.unitId,
    this.colorName,
    this.sizeName,
    this.variantName = '',
    required this.sku,
    this.isActive = true,
  });

  final int? id;
  final String? tempId;
  final int? productColorId;
  final String? productColorTempId;
  final int? sizeId;
  final int? unitId;
  final String? colorName;
  final String? sizeName;
  final String variantName;
  final String sku;
  final bool isActive;

  bool get isPersisted => id != null;
  String get key =>
      SalesUnitsRowKey.fromIdentity(id: id, draftId: tempId).value;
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

class SalesUnitsUnitRead {
  const SalesUnitsUnitRead({
    required this.id,
    required this.name,
    this.symbol = '',
  });
  final int id;
  final String name;
  final String symbol;
  String get label => symbol.trim().isEmpty ? name : '$name ($symbol)';
}

class SalesUnitsVariantsRead {
  const SalesUnitsVariantsRead({
    this.rows = const [],
    this.colors = const [],
    this.sizes = const [],
    this.units = const [],
  });
  final List<SalesUnitsVariantRead> rows;
  final List<SalesUnitsColorRead> colors;
  final List<SalesUnitsSizeRead> sizes;
  final List<SalesUnitsUnitRead> units;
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
    this.productName,
    this.priceLists = const [],
    this.currenciesById = const {},
    this.pricesByPriceList = const {},
    this.priceListLoadFailures = const {},
    this.activePersistedVariantIds = const {},
    this.activeVariants = const [],
    this.inactiveVariantsCount = 0,
    this.barcodeEntries = const [],
    this.rulePrices = const [],
    this.applicableRules = const [],
    this.priceAlerts = const [],
    this.units = const [],
    this.selectedPriceListId,
    this.costCurrencyId,
    this.variantsAvailable = true,
    this.variantDetailsAvailable = true,
    this.barcodesAvailable = true,
    this.pricingAvailable = true,
    this.rulesAvailable = true,
    this.alertsAvailable = true,
    this.quantitiesAvailable = true,
  });

  final String? productName;
  final List<ProductPricingPriceList> priceLists;
  final Map<int, ProductPricingCurrency> currenciesById;
  final Map<int, List<ProductVariantPricing>> pricesByPriceList;
  final Set<int> priceListLoadFailures;
  final Set<int> activePersistedVariantIds;
  final List<SalesUnitsVariantRead> activeVariants;
  final int inactiveVariantsCount;
  final List<SalesUnitsBarcodeRead> barcodeEntries;

  /// Rule prices, applicable rules and alerts belong to selectedPriceListId only.
  final List<ProductRulePricing> rulePrices;
  final List<ProductApplicableRule> applicableRules;
  final List<ProductPriceAlert> priceAlerts;
  final List<SalesUnitsUnitRead> units;
  final int? selectedPriceListId;

  /// Currency of average/last purchase costs returned by the pricing RPC.
  final int? costCurrencyId;
  final bool variantsAvailable;
  final bool variantDetailsAvailable;
  final bool barcodesAvailable;
  final bool pricingAvailable;
  final bool rulesAvailable;
  final bool alertsAvailable;
  final bool quantitiesAvailable;
}
