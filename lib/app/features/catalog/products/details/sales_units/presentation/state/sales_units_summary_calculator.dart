import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_filter_sort.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

enum PriceListUniformityKind { unified, unifiedExcept, varied, missing, loadFailed }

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
  final int missingBarcodeCount;
  final int? missingCostCount;
  final int? belowCostCount;
  final int noRateCount;
  final int inactiveVariantsCount;
}

abstract final class SalesUnitsSummaryCalculator {
  static SalesUnitsSummaryReport compute({
    required VariantsSectionState variantsState,
    required List<ProductBarcodeEntry> barcodeEntries,
    required ProductPricingState pricingState,
    required bool canViewCosts,
    required bool canViewPricing,
  }) {
    final priceListRows = <PriceListSummaryRow>[
      if (canViewPricing)
        for (final list in pricingState.priceLists)
          _summarizePriceList(list, pricingState),
    ];

    final activePersistedIds = {
      for (final row in variantsState.rows)
        if (row.isPersisted && row.isActive && row.id != null) row.id!,
    };
    final activeBarcodeEntries = barcodeEntries
        .where((e) => e.isActive)
        .toList(growable: false);
    final variantsWithPrimary = {
      for (final entry in activeBarcodeEntries)
        if (entry.isPrimary) entry.variantId,
    };
    final missingBarcodeCount = activePersistedIds
        .where((id) => !variantsWithPrimary.contains(id))
        .length;

    final inactiveVariantsCount =
        variantsState.rows.where((row) => !row.isActive).length;

    final activePricingRows = pricingState.variants
        .where((row) => row.isActive)
        .toList(growable: false);
    final missingCostCount = canViewCosts
        ? activePricingRows.where(SalesUnitsFilterSort.hasMissingCost).length
        : null;
    final belowCostCount = canViewCosts
        ? activePricingRows.where(SalesUnitsFilterSort.isBelowCost).length
        : null;
    final noRateCount = canViewPricing
        ? activePricingRows.where(SalesUnitsFilterSort.hasNoRate).length
        : 0;

    return SalesUnitsSummaryReport(
      priceListRows: priceListRows,
      missingBarcodeCount: missingBarcodeCount,
      missingCostCount: missingCostCount,
      belowCostCount: belowCostCount,
      noRateCount: noRateCount,
      inactiveVariantsCount: inactiveVariantsCount,
    );
  }

  static PriceListSummaryRow _summarizePriceList(
    ProductPricingPriceList list,
    ProductPricingState pricingState,
  ) {
    if (pricingState.priceListLoadFailures.contains(list.id)) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.loadFailed,
      );
    }
    final allRows = pricingState.pricesByPriceList[list.id] ?? const [];
    final activeRows = allRows.where((r) => r.isActive).toList(growable: false);
    final rows = activeRows.isNotEmpty ? activeRows : allRows;
    if (rows.isEmpty) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.missing,
        missingCount: 0,
      );
    }

    final missingCount = rows
        .where(
          (r) =>
              SalesUnitsFilterSort.hasNoPrice(r) ||
              SalesUnitsFilterSort.hasNoRate(r),
        )
        .length;
    if (missingCount > 0) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.missing,
        missingCount: missingCount,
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
