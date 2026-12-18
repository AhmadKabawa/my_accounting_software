import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';

enum PriceListUniformityKind {
  unified,
  unifiedExcept,
  varied,
  missing,
  noRate,
  loadFailed,
}

class SalesUnitsPriceGroup {
  const SalesUnitsPriceGroup({
    required this.money,
    required this.variantCount,
    required this.labels,
    required this.moreCount,
  });

  final Money money;
  final int variantCount;
  final List<String> labels;
  final int moreCount;
}

class PriceListSummaryRow {
  const PriceListSummaryRow({
    required this.priceList,
    required this.kind,
    this.groups = const [],
    this.missingCount = 0,
    this.noRateCount = 0,
    this.belowCostCount = 0,
    this.distinctValueCount = 0,
    this.currencyCount = 0,
    this.manualCount = 0,
    this.ruleCount = 0,
    this.minimum,
    this.maximum,
  });

  final ProductPricingPriceList priceList;
  final PriceListUniformityKind kind;
  final List<SalesUnitsPriceGroup> groups;
  final int missingCount;
  final int noRateCount;
  final int belowCostCount;
  final int distinctValueCount;
  final int currencyCount;
  final int manualCount;
  final int ruleCount;
  final Money? minimum;
  final Money? maximum;

  SalesUnitsPriceGroup? get dominantGroup =>
      groups.isEmpty ? null : groups.first;
  List<SalesUnitsPriceGroup> get exceptionGroups =>
      groups.length <= 1 ? const [] : groups.skip(1).take(3).toList();
  int get hiddenGroupCount => groups.length > 4 ? groups.length - 4 : 0;
}

class SalesUnitsDecimalGroup {
  const SalesUnitsDecimalGroup({
    required this.value,
    required this.variantCount,
    required this.labels,
  });

  final Decimal value;
  final int variantCount;
  final List<String> labels;
}

class SalesUnitsQuantitySummary {
  const SalesUnitsQuantitySummary({
    required this.unitId,
    required this.unitLabel,
    required this.total,
    required this.minimum,
    required this.minimumVariant,
    required this.maximum,
    required this.outOfStockCount,
    required this.variantCount,
    required this.complete,
  });

  final int? unitId;
  final String unitLabel;
  final Decimal total;
  final Decimal? minimum;
  final String? minimumVariant;
  final Decimal? maximum;
  final int outOfStockCount;
  final int variantCount;
  final bool complete;
}

class SalesUnitsRuleSummary {
  const SalesUnitsRuleSummary({
    required this.priceListId,
    required this.priceListName,
    required this.available,
    this.rule,
    this.appliedVariantCount = 0,
  });

  final int priceListId;
  final String priceListName;
  final bool available;
  final ProductApplicableRule? rule;
  final int appliedVariantCount;
}

class SalesUnitsSummaryReport {
  const SalesUnitsSummaryReport({
    required this.productName,
    required this.activeVariantCount,
    required this.unpersistedActiveVariantCount,
    required this.barcodeTotalCount,
    required this.inactiveVariantsCount,
    required this.colorCount,
    required this.sizeCount,
    required this.unitLabels,
    required this.priceListRows,
    required this.allPriceListsSame,
    required this.sharedPrice,
    required this.currenciesById,
    required this.costCurrencyId,
    required this.averageCostGroups,
    required this.lastPurchaseCostGroups,
    required this.marginGroups,
    required this.marginPriceListName,
    required this.marginAvailable,
    required this.marginMinimum,
    required this.marginMaximum,
    required this.marginDistinctValueCount,
    required this.averageCostMissingCount,
    required this.lastPurchaseCostMissingCount,
    required this.marginMissingCount,
    required this.missingBarcodeCount,
    required this.missingCostCount,
    required this.belowCostCount,
    required this.noRateCount,
    required this.inactiveCount,
    required this.quantitySummaries,
    required this.quantitiesAvailable,
    required this.rules,
    required this.priceAlertCount,
    required this.priceAlertsAvailable,
    required this.attentionAvailable,
    required this.costsAvailable,
  });

  final String? productName;
  final int? activeVariantCount;
  final int? unpersistedActiveVariantCount;
  final int? barcodeTotalCount;
  final int? inactiveVariantsCount;
  final int? colorCount;
  final int? sizeCount;
  final List<String> unitLabels;
  final List<PriceListSummaryRow> priceListRows;
  final bool allPriceListsSame;
  final Money? sharedPrice;
  final Map<int, ProductPricingCurrency> currenciesById;
  final int? costCurrencyId;
  final List<SalesUnitsPriceGroup> averageCostGroups;
  final List<SalesUnitsPriceGroup> lastPurchaseCostGroups;
  final List<SalesUnitsDecimalGroup> marginGroups;
  final String? marginPriceListName;
  final bool marginAvailable;
  final Decimal? marginMinimum;
  final Decimal? marginMaximum;
  final int marginDistinctValueCount;
  final int averageCostMissingCount;
  final int lastPurchaseCostMissingCount;
  final int marginMissingCount;
  final int? missingBarcodeCount;
  final int? missingCostCount;
  final int? belowCostCount;
  final int? noRateCount;
  final int? inactiveCount;
  final List<SalesUnitsQuantitySummary> quantitySummaries;
  final bool quantitiesAvailable;
  final SalesUnitsRuleSummary? rules;
  final int? priceAlertCount;
  final bool priceAlertsAvailable;
  final bool attentionAvailable;

  /// False until cost rows and their base-currency identity are complete.
  final bool costsAvailable;
}

abstract final class SalesUnitsSummaryCalculator {
  static SalesUnitsSummaryReport compute({
    required SalesUnitsSummaryRead source,
    required bool canViewCatalog,
    required bool canViewCosts,
    required bool canViewPricing,
  }) {
    final activeVariants =
        canViewCatalog &&
            source.variantDetailsAvailable &&
            source.variantsAvailable
        ? source.activeVariants.where((row) => row.isActive).toList()
        : const <SalesUnitsVariantRead>[];
    final activeIds = source.activePersistedVariantIds;

    final priceListRows = <PriceListSummaryRow>[
      if (canViewPricing && source.pricingAvailable)
        for (final list in _orderedPriceLists(source.priceLists))
          source.variantsAvailable
              ? _summarizePriceList(list, source, activeIds, canViewCosts)
              : PriceListSummaryRow(
                  priceList: list,
                  kind: PriceListUniformityKind.loadFailed,
                ),
    ];

    final sharedPrice = _sharedPriceAcrossLists(priceListRows);

    final variantsWithPrimary = {
      for (final entry in source.barcodeEntries)
        if (entry.isActive &&
            entry.isPrimary &&
            activeIds.contains(entry.variantId))
          entry.variantId,
    };
    final missingBarcodeCount =
        canViewCatalog && source.variantsAvailable && source.barcodesAvailable
        ? activeIds.difference(variantsWithPrimary).length
        : null;

    final canonicalRows = _uniqueActiveRows(source, activeIds);
    final completePricingRows = canonicalRows.length == activeIds.length;
    // The pricing RPC returns costs in the configured base currency; the
    // composition adapter supplies that currency identity from getCurrencies.
    final costRowsAvailable =
        canViewCosts &&
        source.costCurrencyId != null &&
        source.variantsAvailable &&
        source.pricingAvailable &&
        source.priceLists.isNotEmpty &&
        completePricingRows;
    final averageCostGroups = costRowsAvailable
        ? _moneyGroups(
            canonicalRows,
            (row) => row.averageCost,
            source.costCurrencyId!,
          )
        : const <SalesUnitsPriceGroup>[];
    final lastPurchaseCostGroups = costRowsAvailable
        ? _moneyGroups(
            canonicalRows,
            (row) => row.lastPurchaseCost,
            source.costCurrencyId!,
          )
        : const <SalesUnitsPriceGroup>[];
    final marginPriceList =
        source.priceLists
            .where((list) => list.id == source.selectedPriceListId)
            .firstOrNull ??
        _orderedPriceLists(source.priceLists).firstOrNull;
    final marginAvailable =
        costRowsAvailable &&
        marginPriceList != null &&
        !source.priceListLoadFailures.contains(marginPriceList.id);
    final marginRowsById = <int, ProductVariantPricing>{};
    if (marginAvailable) {
      for (final row
          in source.pricesByPriceList[marginPriceList.id] ?? const []) {
        if (row.isActive && activeIds.contains(row.variantId)) {
          marginRowsById.putIfAbsent(row.variantId, () => row);
        }
      }
    }
    final marginRows = marginRowsById.values.toList(growable: false);
    final marginGroups = marginAvailable
        ? _marginGroups(marginRows)
        : const <SalesUnitsDecimalGroup>[];
    final marginValues = marginRows
        .map((row) => Decimal.tryParse(row.profitMargin?.trim() ?? ''))
        .whereType<Decimal>()
        .toList();
    final marginMissingCount = marginAvailable
        ? activeIds.difference(marginRowsById.keys.toSet()).length +
              _uniqueVariantCount(
                marginRows.where(
                  (row) =>
                      Decimal.tryParse(row.profitMargin?.trim() ?? '') == null,
                ),
              )
        : 0;
    final missingCostCount =
        canViewCosts &&
            source.variantsAvailable &&
            source.pricingAvailable &&
            source.priceLists.isNotEmpty &&
            completePricingRows
        ? _uniqueVariantCount(
            canonicalRows.where(SalesUnitsPriceFilters.hasMissingCost),
          )
        : null;
    final selectedRows = source.selectedPriceListId == null
        ? const <ProductVariantPricing>[]
        : (source.pricesByPriceList[source.selectedPriceListId] ?? const [])
              .where(
                (row) => row.isActive && activeIds.contains(row.variantId),
              );
    final selectedListFailed =
        source.selectedPriceListId != null &&
        source.priceListLoadFailures.contains(source.selectedPriceListId);
    final belowCostCount =
        canViewCosts &&
            source.variantsAvailable &&
            source.pricingAvailable &&
            source.selectedPriceListId != null &&
            !selectedListFailed
        ? _uniqueVariantCount(
            selectedRows.where(SalesUnitsPriceFilters.isBelowCost),
          )
        : null;
    final noRateCount =
        canViewPricing &&
            source.variantsAvailable &&
            source.pricingAvailable &&
            source.selectedPriceListId != null &&
            !selectedListFailed
        ? _uniqueVariantCount(
            selectedRows.where(SalesUnitsPriceFilters.hasNoRate),
          )
        : null;

    final inactiveCount = canViewCatalog && source.variantsAvailable
        ? source.inactiveVariantsCount
        : null;
    final hasUnpersistedActiveVariant = activeVariants.any(
      (variant) => variant.isActive && variant.id == null,
    );
    final hasUnknownQuantityUnit = activeVariants.any(
      (variant) =>
          variant.id != null &&
          activeIds.contains(variant.id) &&
          (variant.unitId == null ||
              !source.units.any((unit) => unit.id == variant.unitId)),
    );
    final quantitiesAvailable =
        canViewCatalog &&
        source.quantitiesAvailable &&
        !hasUnknownQuantityUnit &&
        !hasUnpersistedActiveVariant;
    final quantitySummaries = quantitiesAvailable
        ? _summarizeQuantities(source, activeVariants, activeIds)
        : const <SalesUnitsQuantitySummary>[];

    final selectedList = source.priceLists
        .where((list) => list.id == source.selectedPriceListId)
        .firstOrNull;
    final selectedRulesAvailable =
        source.rulesAvailable &&
        source.variantsAvailable &&
        !selectedListFailed;
    final selectedAlertsAvailable =
        source.selectedPriceListId == null ||
        (source.alertsAvailable && !selectedListFailed);
    final winningRule = source.applicableRules
        .where((rule) => rule.isWinning)
        .firstOrNull;
    final rules = canViewPricing && selectedList != null
        ? SalesUnitsRuleSummary(
            priceListId: selectedList.id,
            priceListName: selectedList.name,
            available: selectedRulesAvailable,
            rule: selectedRulesAvailable ? winningRule : null,
            appliedVariantCount: winningRule == null
                ? 0
                : _uniqueVariantCount(
                    selectedRows.where(
                      (row) => row.winningRuleId == winningRule.ruleId,
                    ),
                  ),
          )
        : null;

    final attentionAvailable =
        source.variantsAvailable &&
        source.pricingAvailable &&
        source.priceListLoadFailures.isEmpty &&
        (!canViewCatalog || source.barcodesAvailable) &&
        (!canViewCosts ||
            (missingCostCount != null && belowCostCount != null)) &&
        selectedAlertsAvailable;

    return SalesUnitsSummaryReport(
      productName: source.productName,
      activeVariantCount:
          canViewCatalog &&
              source.variantDetailsAvailable &&
              source.variantsAvailable
          ? activeVariants.length
          : null,
      unpersistedActiveVariantCount:
          canViewCatalog &&
              source.variantDetailsAvailable &&
              source.variantsAvailable
          ? activeVariants.where((variant) => variant.id == null).length
          : null,
      barcodeTotalCount:
          canViewCatalog &&
              source.variantsAvailable &&
              source.barcodesAvailable &&
              (activeIds.isNotEmpty || activeVariants.isEmpty)
          ? activeIds.length
          : null,
      inactiveVariantsCount: inactiveCount,
      colorCount:
          canViewCatalog &&
              source.variantDetailsAvailable &&
              source.variantsAvailable
          ? activeVariants
                .map(
                  (row) =>
                      row.productColorId ??
                      (row.productColorTempId == null
                          ? null
                          : row.productColorTempId),
                )
                .whereType<Object>()
                .toSet()
                .length
          : null,
      sizeCount:
          canViewCatalog &&
              source.variantDetailsAvailable &&
              source.variantsAvailable
          ? activeVariants
                .map((row) => row.sizeId)
                .whereType<int>()
                .toSet()
                .length
          : null,
      unitLabels:
          canViewCatalog &&
              source.variantDetailsAvailable &&
              source.variantsAvailable
          ? _unitLabels(activeVariants, source)
          : const [],
      priceListRows: priceListRows,
      allPriceListsSame: sharedPrice != null && priceListRows.length > 1,
      sharedPrice: sharedPrice,
      currenciesById: source.currenciesById,
      costCurrencyId: costRowsAvailable ? source.costCurrencyId : null,
      averageCostGroups: averageCostGroups,
      lastPurchaseCostGroups: lastPurchaseCostGroups,
      marginGroups: marginGroups,
      marginPriceListName: marginAvailable ? marginPriceList.name : null,
      marginAvailable: marginAvailable,
      marginMinimum: marginAvailable && marginValues.isNotEmpty
          ? marginValues.reduce((a, b) => a < b ? a : b)
          : null,
      marginMaximum: marginAvailable && marginValues.isNotEmpty
          ? marginValues.reduce((a, b) => a > b ? a : b)
          : null,
      marginDistinctValueCount: marginGroups.length,
      averageCostMissingCount: _uniqueVariantCount(
        canonicalRows.where(
          (row) => Decimal.tryParse(row.averageCost?.trim() ?? '') == null,
        ),
      ),
      lastPurchaseCostMissingCount: _uniqueVariantCount(
        canonicalRows.where(
          (row) => Decimal.tryParse(row.lastPurchaseCost?.trim() ?? '') == null,
        ),
      ),
      marginMissingCount: marginMissingCount,
      missingBarcodeCount: missingBarcodeCount,
      missingCostCount: missingCostCount,
      belowCostCount: belowCostCount,
      noRateCount: noRateCount,
      inactiveCount: inactiveCount,
      quantitySummaries: quantitySummaries,
      quantitiesAvailable: quantitiesAvailable,
      rules: rules,
      priceAlertCount:
          canViewPricing &&
              selectedAlertsAvailable &&
              source.selectedPriceListId != null
          ? source.priceAlerts
                .where(
                  (alert) => alert.priceListId == source.selectedPriceListId,
                )
                .map((alert) => alert.variantId)
                .toSet()
                .length
          : null,
      priceAlertsAvailable: selectedAlertsAvailable,
      attentionAvailable: attentionAvailable,
      costsAvailable: costRowsAvailable,
    );
  }

  static Money? _sharedPriceAcrossLists(List<PriceListSummaryRow> rows) {
    if (rows.length < 2) return null;
    final first = rows.first;
    if (first.kind != PriceListUniformityKind.unified ||
        first.groups.length != 1 ||
        first.missingCount > 0 ||
        first.noRateCount > 0)
      return null;
    final shared = first.groups.single.money;
    for (final row in rows.skip(1)) {
      if (row.kind != PriceListUniformityKind.unified ||
          row.groups.length != 1 ||
          row.missingCount > 0 ||
          row.noRateCount > 0 ||
          row.groups.single.money != shared)
        return null;
    }
    return shared;
  }

  static List<ProductPricingPriceList> _orderedPriceLists(
    List<ProductPricingPriceList> lists,
  ) {
    final result = [...lists];
    result.sort((a, b) {
      if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return result;
  }

  static bool _validAmount(String? value) =>
      Decimal.tryParse(value?.trim() ?? '') != null;

  static List<ProductVariantPricing> _uniqueActiveRows(
    SalesUnitsSummaryRead source,
    Set<int> activeIds,
  ) {
    final byId = <int, ProductVariantPricing>{};
    for (final list in _orderedPriceLists(source.priceLists)) {
      if (source.priceListLoadFailures.contains(list.id)) continue;
      for (final row in source.pricesByPriceList[list.id] ?? const []) {
        if (row.isActive && activeIds.contains(row.variantId)) {
          final existing = byId[row.variantId];
          if (existing == null) {
            byId[row.variantId] = row;
          } else {
            byId[row.variantId] = existing.copyWith(
              averageCost: _validAmount(existing.averageCost)
                  ? existing.averageCost
                  : row.averageCost,
              lastPurchaseCost: _validAmount(existing.lastPurchaseCost)
                  ? existing.lastPurchaseCost
                  : row.lastPurchaseCost,
              profitMargin: _validAmount(existing.profitMargin)
                  ? existing.profitMargin
                  : row.profitMargin,
            );
          }
        }
      }
    }
    return byId.values.toList(growable: false);
  }

  static int _uniqueVariantCount(Iterable<ProductVariantPricing> rows) =>
      rows.map((row) => row.variantId).toSet().length;

  static PriceListSummaryRow _summarizePriceList(
    ProductPricingPriceList list,
    SalesUnitsSummaryRead source,
    Set<int> activeIds,
    bool canViewCosts,
  ) {
    if (source.priceListLoadFailures.contains(list.id)) {
      return PriceListSummaryRow(
        priceList: list,
        kind: PriceListUniformityKind.loadFailed,
      );
    }
    final rowsById = <int, ProductVariantPricing>{};
    for (final row in source.pricesByPriceList[list.id] ?? const []) {
      if (row.isActive && activeIds.contains(row.variantId)) {
        rowsById.putIfAbsent(row.variantId, () => row);
      }
    }
    final rows = rowsById.values.toList(growable: false);
    final missingIds = activeIds.difference(rowsById.keys.toSet());
    final explicitMissingIds = rows
        .where(SalesUnitsPriceFilters.hasNoPrice)
        .map((row) => row.variantId)
        .toSet();
    final missingCount = missingIds.union(explicitMissingIds).length;
    final noRateCount = _uniqueVariantCount(
      rows.where(SalesUnitsPriceFilters.hasNoRate),
    );
    final valuedRows = rows
        .where((row) {
          return !SalesUnitsPriceFilters.hasNoPrice(row) &&
              !SalesUnitsPriceFilters.hasNoRate(row) &&
              row.effectivePrice != null &&
              row.effectivePrice!.trim().isNotEmpty;
        })
        .toList(growable: false);

    final groupsByMoney = <Money, List<ProductVariantPricing>>{};
    final sources = <String, int>{};
    for (final row in valuedRows) {
      final amount = Decimal.tryParse(row.effectivePrice!);
      if (amount == null) continue;
      final currencyId = row.effectiveCurrencyId ?? list.currencyId;
      final money = Money(amount, currencyId);
      groupsByMoney.putIfAbsent(money, () => []).add(row);
      final sourceKey = row.priceSource.toUpperCase();
      sources[sourceKey] = (sources[sourceKey] ?? 0) + 1;
    }

    final entries = groupsByMoney.entries.toList()
      ..sort((a, b) {
        final count = b.value.length.compareTo(a.value.length);
        if (count != 0) return count;
        final currency = a.key.currencyId.compareTo(b.key.currencyId);
        return currency != 0 ? currency : a.key.amount.compareTo(b.key.amount);
      });
    final groups = [
      for (final entry in entries) _priceGroup(entry.key, entry.value),
    ];
    final distinctCurrencies = groups
        .map((group) => group.money.currencyId)
        .toSet();
    final kind = groups.length <= 1
        ? (missingCount > 0
              ? PriceListUniformityKind.missing
              : noRateCount > 0
              ? PriceListUniformityKind.noRate
              : PriceListUniformityKind.unified)
        : _isDominantWithFewExceptions(groups, missingCount, noRateCount)
        ? PriceListUniformityKind.unifiedExcept
        : PriceListUniformityKind.varied;

    return PriceListSummaryRow(
      priceList: list,
      kind: kind,
      groups: groups,
      missingCount: missingCount,
      noRateCount: noRateCount,
      distinctValueCount: groups.length,
      currencyCount: distinctCurrencies.length,
      manualCount: sources['MANUAL'] ?? 0,
      ruleCount: (sources['RULE'] ?? 0) + (sources['AUTOMATIC'] ?? 0),
      belowCostCount: canViewCosts
          ? _uniqueVariantCount(rows.where(SalesUnitsPriceFilters.isBelowCost))
          : 0,
      minimum: _extremeMoney(groups, minimum: true),
      maximum: _extremeMoney(groups, minimum: false),
    );
  }

  static List<SalesUnitsPriceGroup> _moneyGroups(
    List<ProductVariantPricing> rows,
    String? Function(ProductVariantPricing) amountOf,
    int currencyId,
  ) {
    final grouped = <Money, List<ProductVariantPricing>>{};
    for (final row in rows) {
      final raw = amountOf(row);
      final amount = raw == null ? null : Decimal.tryParse(raw);
      if (amount == null) continue;
      final money = Money(amount, currencyId);
      grouped.putIfAbsent(money, () => []).add(row);
    }
    final entries = grouped.entries.toList()
      ..sort((a, b) {
        final count = b.value.length.compareTo(a.value.length);
        return count != 0 ? count : a.key.amount.compareTo(b.key.amount);
      });
    return [for (final entry in entries) _priceGroup(entry.key, entry.value)];
  }

  static SalesUnitsPriceGroup _priceGroup(
    Money money,
    List<ProductVariantPricing> rows,
  ) {
    final labels = _labelsForGroup(rows);
    return SalesUnitsPriceGroup(
      money: money,
      variantCount: rows.length,
      labels: labels,
      moreCount: labels.length == 1 && rows.length > 1
          ? 0
          : rows.length > labels.length
          ? rows.length - labels.length
          : 0,
    );
  }

  static List<SalesUnitsDecimalGroup> _marginGroups(
    List<ProductVariantPricing> rows,
  ) {
    final grouped = <Decimal, List<ProductVariantPricing>>{};
    for (final row in rows) {
      final raw = row.profitMargin;
      final value = raw == null ? null : Decimal.tryParse(raw);
      if (value == null) continue;
      grouped.putIfAbsent(value, () => []).add(row);
    }
    final entries = grouped.entries.toList()
      ..sort((a, b) {
        final count = b.value.length.compareTo(a.value.length);
        return count != 0 ? count : a.key.compareTo(b.key);
      });
    return [
      for (final entry in entries)
        SalesUnitsDecimalGroup(
          value: entry.key,
          variantCount: entry.value.length,
          labels: _labelsForGroup(entry.value),
        ),
    ];
  }

  static Money? _extremeMoney(
    List<SalesUnitsPriceGroup> groups, {
    required bool minimum,
  }) {
    if (groups.isEmpty) return null;
    final currencyIds = groups.map((group) => group.money.currencyId).toSet();
    if (currencyIds.length != 1) return null;
    final sorted = [...groups]..sort((a, b) => a.money.compareTo(b.money));
    return minimum ? sorted.first.money : sorted.last.money;
  }

  static List<String> _labelsForGroup(List<ProductVariantPricing> rows) {
    if (rows.isEmpty) return const [];
    final colors = rows.map((row) => row.colorName?.trim() ?? '').toSet();
    if (rows.length > 1 && colors.length == 1 && colors.first.isNotEmpty) {
      return [colors.first];
    }
    final sizes = rows.map((row) => row.sizeName?.trim() ?? '').toSet();
    if (rows.length > 1 && sizes.length == 1 && sizes.first.isNotEmpty) {
      return [sizes.first];
    }
    return [for (final row in rows.take(3)) _labelForVariant(row)];
  }

  static bool _isDominantWithFewExceptions(
    List<SalesUnitsPriceGroup> groups,
    int missingCount,
    int noRateCount,
  ) {
    if (groups.isEmpty || missingCount + noRateCount > 3) return false;
    final dominant = groups.first.variantCount;
    final exceptions = groups
        .skip(1)
        .fold<int>(
          missingCount + noRateCount,
          (total, group) => total + group.variantCount,
        );
    return dominant > exceptions && exceptions <= 3;
  }

  static List<SalesUnitsQuantitySummary> _summarizeQuantities(
    SalesUnitsSummaryRead source,
    List<SalesUnitsVariantRead> variants,
    Set<int> activeIds,
  ) {
    final preferred = source.priceLists
        .where((list) => list.id == source.selectedPriceListId)
        .toList();
    final candidates = [
      ...preferred,
      ..._orderedPriceLists(
        source.priceLists,
      ).where((list) => list.id != source.selectedPriceListId),
    ];
    ProductPricingPriceList? list;
    var bestCoverage = -1;
    for (final candidate in candidates) {
      if (source.priceListLoadFailures.contains(candidate.id) ||
          !source.pricesByPriceList.containsKey(candidate.id))
        continue;
      final coverage = activeIds.isEmpty
          ? 0
          : (source.pricesByPriceList[candidate.id] ?? const [])
                .where(
                  (row) => row.isActive && activeIds.contains(row.variantId),
                )
                .where(
                  (row) =>
                      Decimal.tryParse(row.quantityOnHand?.trim() ?? '') !=
                      null,
                )
                .map((row) => row.variantId)
                .toSet()
                .length;
      if (coverage > bestCoverage) {
        bestCoverage = coverage;
        list = candidate;
      }
      if (activeIds.isNotEmpty && coverage == activeIds.length) break;
      if (activeIds.isEmpty) break;
    }
    if (list == null) return const [];

    final rowsById = <int, ProductVariantPricing>{};
    for (final row in source.pricesByPriceList[list.id] ?? const []) {
      if (row.isActive && activeIds.contains(row.variantId)) {
        rowsById.putIfAbsent(row.variantId, () => row);
      }
    }
    final grouped =
        <int?, List<(ProductVariantPricing?, SalesUnitsVariantRead)>>{};
    for (final variant in variants.where(
      (item) => item.id != null && activeIds.contains(item.id),
    )) {
      final row = rowsById[variant.id];
      grouped.putIfAbsent(variant.unitId, () => []).add((row, variant));
    }
    final entries = grouped.entries.toList()
      ..sort(
        (a, b) => _unitLabel(
          a.key ?? -1,
          source,
        ).compareTo(_unitLabel(b.key ?? -1, source)),
      );
    return [
      for (final entry in entries)
        _quantityGroup(entry.key, entry.value, source),
    ];
  }

  static SalesUnitsQuantitySummary _quantityGroup(
    int? unitId,
    List<(ProductVariantPricing?, SalesUnitsVariantRead)> rows,
    SalesUnitsSummaryRead source,
  ) {
    var total = Decimal.zero;
    Decimal? minimum;
    Decimal? maximum;
    String? minimumVariant;
    var outOfStock = 0;
    var complete = true;
    for (final entry in rows) {
      final row = entry.$1;
      if (row == null) {
        complete = false;
        continue;
      }
      final quantity = Decimal.tryParse(row.quantityOnHand ?? '');
      if (quantity == null) {
        complete = false;
        continue;
      }
      total += quantity;
      if (quantity <= Decimal.zero) outOfStock++;
      if (minimum == null || quantity < minimum) {
        minimum = quantity;
        minimumVariant = _labelForVariant(row);
      }
      if (maximum == null || quantity > maximum) maximum = quantity;
    }
    final unitLabel = unitId == null ? '' : _unitLabel(unitId, source);
    return SalesUnitsQuantitySummary(
      unitId: unitId,
      unitLabel: unitLabel,
      total: total,
      minimum: complete ? minimum : null,
      minimumVariant: complete ? minimumVariant : null,
      maximum: complete ? maximum : null,
      outOfStockCount: complete ? outOfStock : 0,
      variantCount: rows.length,
      complete: complete,
    );
  }

  static String _unitLabel(int unitId, SalesUnitsSummaryRead source) =>
      source.units
          .where((unit) => unit.id == unitId)
          .map((unit) => unit.label)
          .firstOrNull ??
      unitId.toString();

  static List<String> _unitLabels(
    List<SalesUnitsVariantRead> variants,
    SalesUnitsSummaryRead source,
  ) {
    final ids = variants
        .map((row) => row.unitId)
        .whereType<int>()
        .where((id) => source.units.any((unit) => unit.id == id))
        .toSet();
    final labels = ids.map((id) => _unitLabel(id, source)).toList()..sort();
    return labels;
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
