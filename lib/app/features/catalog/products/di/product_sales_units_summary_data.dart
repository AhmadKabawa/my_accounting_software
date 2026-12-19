import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

class ProductSalesUnitsSummarySnapshot {
  const ProductSalesUnitsSummarySnapshot({
    required this.report,
    required this.variantsAvailable,
    required this.barcodesAvailable,
    required this.pricingAvailable,
  });

  final SalesUnitsSummaryReport report;
  final bool variantsAvailable;
  final bool barcodesAvailable;
  final bool pricingAvailable;

  bool get hasUnavailableSources =>
      !variantsAvailable || !barcodesAvailable || !pricingAvailable;
}

abstract final class ProductSalesUnitsSummaryData {
  static ProductSalesUnitsSummarySnapshot compute({
    required VariantsSectionState variants,
    required ProductPricingState pricing,
    required ProductBarcodesSection? barcodes,
    required bool canViewCatalog,
    required bool canViewCosts,
    required bool canViewPricing,
  }) {
    final variantsAvailable =
        !canViewCatalog || variants.status == VariantsLoadStatus.ready;
    final barcodesAvailable =
        !canViewCatalog || (barcodes != null && !barcodes.failed);
    final pricingAvailable =
        !canViewPricing ||
        pricing.failure == null ||
        pricing.priceListLoadFailures.isNotEmpty;

    final colorNames = {
      for (final color in variants.colors) color.key: color.name,
    };
    final sizeNames = {for (final size in variants.sizes) size.id: size.name};
    final activeVariants = canViewCatalog && variantsAvailable
        ? [
            for (final row in variants.rows)
              if (row.isActive)
                SalesUnitsVariantRead(
                  id: row.id,
                  tempId: row.tempId,
                  productColorId: row.productColorId,
                  productColorTempId: row.productColorTempId,
                  sizeId: row.sizeId,
                  unitId: row.unitId,
                  colorName:
                      colorNames[row.productColorId != null
                          ? 'id:${row.productColorId}'
                          : row.productColorTempId != null
                          ? 'temp:${row.productColorTempId}'
                          : ''],
                  sizeName: sizeNames[row.sizeId],
                  variantName: row.variantName,
                  sku: row.sku,
                  isActive: row.isActive,
                ),
          ]
        : const <SalesUnitsVariantRead>[];

    final Set<int> activeIds = canViewCatalog
        ? <int>{
            if (variantsAvailable)
              for (final row in variants.rows)
                if (row.id != null && row.isActive) row.id!,
          }
        : <int>{
            for (final list in pricing.priceLists)
              if (!pricing.priceListLoadFailures.contains(list.id))
                for (final row
                    in pricing.pricesByPriceList[list.id] ?? const [])
                  if (row.isActive) row.variantId,
          };

    final source = SalesUnitsSummaryRead(
      productName: pricing.productName,
      priceLists: pricing.priceLists,
      currenciesById: pricing.currenciesById,
      pricesByPriceList: pricing.pricesByPriceList,
      priceListLoadFailures: pricing.priceListLoadFailures,
      activePersistedVariantIds: activeIds,
      activeVariants: activeVariants,
      inactiveVariantsCount: canViewCatalog && variantsAvailable
          ? variants.rows.where((row) => !row.isActive).length
          : 0,
      barcodeEntries: [
        if (canViewCatalog && barcodesAvailable)
          for (final row in barcodes!.activeBarcodes)
            SalesUnitsBarcodeRead(
              variantId: row.variantId,
              barcode: row.barcode,
              barcodeType: row.barcodeType,
              isPrimary: row.isPrimary,
              isActive: row.isActive,
            ),
      ],
      rulePrices: canViewPricing ? pricing.rulePrices : const [],
      applicableRules: canViewPricing ? pricing.applicableRules : const [],
      priceAlerts: canViewPricing ? pricing.priceAlerts : const [],
      units: [
        if (canViewCatalog && variantsAvailable)
          for (final unit in variants.units)
            SalesUnitsUnitRead(
              id: unit.id,
              name: unit.name,
              symbol: unit.symbol,
            ),
      ],
      selectedPriceListId: pricing.selectedPriceList?.id,
      costCurrencyId: canViewCosts ? pricing.baseCurrency?.id : null,
      variantsAvailable: variantsAvailable,
      variantDetailsAvailable: canViewCatalog && variantsAvailable,
      barcodesAvailable: barcodesAvailable,
      pricingAvailable: pricingAvailable,
      rulesAvailable:
          !pricing.rulePricingUnavailable &&
          !pricing.applicableRulesUnavailable,
      alertsAvailable: !pricing.priceAlertsUnavailable,
      quantitiesAvailable:
          canViewCatalog &&
          variantsAvailable &&
          pricing.priceLists.any(
            (list) =>
                !pricing.priceListLoadFailures.contains(list.id) &&
                (activeIds.isEmpty ||
                    (pricing.pricesByPriceList[list.id] ?? const []).any(
                      (row) =>
                          row.isActive && activeIds.contains(row.variantId),
                    )),
          ),
    );

    return ProductSalesUnitsSummarySnapshot(
      report: SalesUnitsSummaryCalculator.compute(
        source: source,
        canViewCatalog: canViewCatalog,
        canViewCosts: canViewCosts,
        canViewPricing: canViewPricing,
      ),
      variantsAvailable: variantsAvailable,
      barcodesAvailable: barcodesAvailable,
      pricingAvailable: pricingAvailable,
    );
  }
}
