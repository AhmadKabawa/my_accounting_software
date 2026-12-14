import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';

enum PriceListUniformityKind { unified, unifiedExcept, varied, missing, noRate, loadFailed }

class PriceListSummaryRow {
  const PriceListSummaryRow({
    required this.priceList,
    required this.kind,
    this.missingCount = 0,
    this.exceptionLabels = const [],
  });

  final ProductPricingPriceList priceList;
  final PriceListUniformityKind kind;
  final int missingCount;
  final List<String> exceptionLabels;
}

class SalesUnitsSummaryReport {
  const SalesUnitsSummaryReport({
    required this.priceListRows,
    required this.missingBarcodeCount,
    required this.missingCostCount,
    required this.belowCostCount,
    required this.noRateCount,
    required this.inactiveVariantsCount,
  });

  final List<PriceListSummaryRow> priceListRows;
  final int? missingBarcodeCount;
  final int? missingCostCount;
  final int? belowCostCount;
  final int? noRateCount;
  final int? inactiveVariantsCount;
}

abstract final class SalesUnitsSummaryCalculator {
  static SalesUnitsSummaryReport compute({
    required SalesUnitsSummaryRead source,
    required bool canViewCatalog,
    required bool canViewCosts,
    required bool canViewPricing,
  }) {
    final priceListRows = <PriceListSummaryRow>[
      if (canViewPricing && source.pricingAvailable)
        for (final list in source.priceLists) _summarizePriceList(list, source),
    ];

    final variantsWithPrimary = {
      for (final entry in source.barcodeEntries)
        if (entry.isActive && entry.isPrimary) entry.variantId,
    };
    final missingBarcodeCount = canViewCatalog &&
            source.variantsAvailable &&
            source.barcodesAvailable
        ? source.activePersistedVariantIds
            .where((id) => !variantsWithPrimary.contains(id))
            .length
        : null;

    final pricingCountsAvailable =
        source.pricingAvailable && source.priceListLoadFailures.isEmpty;
    final missingCostCount = canViewCosts && pricingCountsAvailable
        ? source.activePricingRows.where(SalesUnitsPriceFilters.hasMissingCost).length
        : null;
    final belowCostCount = canViewCosts && pricingCountsAvailable
        ? source.activePricingRows.where(SalesUnitsPriceFilters.isBelowCost).length
        : null;
    final noRateCount = canViewPricing && pricingCountsAvailable
        ? source.activePricingRows.where(SalesUnitsPriceFilters.hasNoRate).length
        : null;

    return SalesUnitsSummaryReport(
      priceListRows: priceListRows,
      missingBarcodeCount: missingBarcodeCount,
      missingCostCount: missingCostCount,
      belowCostCount: belowCostCount,
      noRateCount: noRateCount,
      inactiveVariantsCount: canViewCatalog && source.variantsAvailable
          ? source.inactiveVariantsCount
          : null,
    );
  }

  static PriceListSummaryRow _summarizePriceList(
    ProductPricingPriceList list,
    SalesUnitsSummaryRead source,
  ) {
    if (source.priceListLoadFailures.contains(list.id)) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.loadFailed,
      );
    }
    final allRows = source.pricesByPriceList[list.id] ?? const [];
    final activeRows = allRows.where((r) => r.isActive).toList(growable: false);
    final rows = activeRows.isNotEmpty ? activeRows : allRows;
    if (rows.isEmpty) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.missing,
        missingCount: 0,
      );
    }

    final missingCount = rows.where(SalesUnitsPriceFilters.hasNoPrice).length;
    if (missingCount > 0) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.missing,
        missingCount: missingCount,
      );
    }

    final noRateCount = rows.where(SalesUnitsPriceFilters.hasNoRate).length;
    if (noRateCount > 0) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.noRate,
        missingCount: noRateCount,
      );
    }

    final groups = <String, List<ProductVariantPricing>>{};
    for (final row in rows) {
      final normalized =
          Decimal.tryParse(row.effectivePrice ?? '')?.toString() ??
          (row.effectivePrice ?? '');
      groups.putIfAbsent(normalized, () => []).add(row);
    }
    if (groups.length <= 1) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.unified,
      );
    }

    final sortedGroups = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    final dominant = sortedGroups.first;
    final exceptions = [
      for (final entry in sortedGroups.skip(1)) ...entry.value,
    ];
    if (dominant.value.length > exceptions.length && exceptions.length <= 3) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.unifiedExcept,
        exceptionLabels: [
          for (final item in exceptions) _labelForVariant(item),
        ],
      );
    }

    return PriceListSummaryRow(
      priceList: list,
      kind: PriceListUniformityKind.varied,
    );
  }

  static String _labelForVariant(ProductVariantPricing row) {
    final parts = [
      if (row.colorName != null && row.colorName!.trim().isNotEmpty)
        row.colorName!.trim(),
      if (row.sizeName != null && row.sizeName!.trim().isNotEmpty)
        row.sizeName!.trim(),
    ];
    return parts.isEmpty ? row.sku : parts.join(' / ');
  }
}
