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
    final pricingAvailable = !canViewPricing ||
        pricing.failure == null ||
        pricing.priceLists.isNotEmpty;
    final source = SalesUnitsSummaryRead(
      priceLists: pricing.priceLists,
      pricesByPriceList: pricing.pricesByPriceList,
      priceListLoadFailures: pricing.priceListLoadFailures,
      activePersistedVariantIds: {
        if (canViewCatalog)
          for (final row in variants.rows)
            if (row.id != null && row.isActive) row.id!,
      },
      inactiveVariantsCount: canViewCatalog
          ? variants.rows
              .where((row) => row.id != null && !row.isActive)
              .length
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
      activePricingRows: [
        if (canViewPricing)
          for (final rows in pricing.pricesByPriceList.values)
            for (final row in rows)
              if (row.isActive) row,
      ],
      variantsAvailable: variantsAvailable,
      barcodesAvailable: barcodesAvailable,
      pricingAvailable: pricingAvailable,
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
