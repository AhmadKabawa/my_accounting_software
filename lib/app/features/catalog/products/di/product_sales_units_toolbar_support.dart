import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';

abstract final class ProductSalesUnitsToolbarSupport {
  static List<FilterBarFilter> activeFilters(
    BuildContext context,
    SalesUnitsViewController controller, {
    Map<String, String> colorNamesByKey = const {},
    Map<int, String> sizeNamesById = const {},
  }) {
    final query = controller.state.query;
    final filters = <FilterBarFilter>[
      if (query.search.trim().isNotEmpty)
        FilterBarFilter(
          id: FilterBar.searchFilterId,
          label: SalesUnitsKeys.searchHint,
          value: query.search,
          onRemove: () => controller.setSearch(''),
        ),
      if (query.colorKey != null)
        FilterBarFilter(
          id: 'color',
          label: SalesUnitsKeys.filterColor,
          value: colorNamesByKey[query.colorKey] ?? query.colorKey!,
          onRemove: () => controller.setColorFilter(null),
        ),
      if (query.sizeId != null)
        FilterBarFilter(
          id: 'size',
          label: SalesUnitsKeys.filterSize,
          value: sizeNamesById[query.sizeId] ?? query.sizeId.toString(),
          onRemove: () => controller.setSizeFilter(null),
        ),
      if (query.status != SalesUnitsStatusFilter.all)
        FilterBarFilter(
          id: 'status',
          label: SalesUnitsKeys.filterStatus,
          value:
              (query.status == SalesUnitsStatusFilter.active
                      ? SalesUnitsKeys.statusActive
                      : SalesUnitsKeys.statusInactive)
                  .tr(context: context),
          onRemove: () =>
              controller.setStatusFilter(SalesUnitsStatusFilter.all),
        ),
    ];
    if (query.priceListIds.isNotEmpty) {
      filters.add(
        FilterBarFilter(
          id: 'priceListIds',
          label: SalesUnitsShellKeys.selectedPriceLists,
          value: query.priceListIds.length.toString(),
          onRemove: () => controller.setPriceListFilter(const <int>{}),
        ),
      );
    }
    switch (controller.state.activeTab) {
      case SalesUnitsTab.variants:
        if (query.variantRecord != SalesUnitsVariantRecordFilter.all) {
          filters.add(
            FilterBarFilter(
              id: 'variantRecord',
              label: SalesUnitsKeys.filterRecordState,
              value:
                  (query.variantRecord == SalesUnitsVariantRecordFilter.draft
                          ? SalesUnitsKeys.recordDraft
                          : SalesUnitsKeys.recordSaved)
                      .tr(context: context),
              onRemove: () => controller.setVariantRecordFilter(
                SalesUnitsVariantRecordFilter.all,
              ),
            ),
          );
        }
        if (query.brokenReferenceOnly) {
          filters.add(
            FilterBarFilter(
              id: 'brokenReference',
              label: SalesUnitsKeys.tabVariants,
              value: SalesUnitsKeys.filterBrokenRef.tr(context: context),
              onRemove: () => controller.setBrokenReferenceOnly(false),
            ),
          );
        }
        break;
      case SalesUnitsTab.price:
        if (query.priceSource != SalesUnitsPriceSourceFilter.all) {
          filters.add(
            FilterBarFilter(
              id: 'priceSource',
              label: SalesUnitsKeys.filterPriceSource,
              value:
                  (query.priceSource == SalesUnitsPriceSourceFilter.manual
                          ? SalesUnitsKeys.sourceManual
                          : SalesUnitsKeys.sourceRule)
                      .tr(context: context),
              onRemove: () => controller.setPriceSourceFilter(
                SalesUnitsPriceSourceFilter.all,
              ),
            ),
          );
        }
        if (query.priceIssue != SalesUnitsPriceIssueFilter.all) {
          final label = switch (query.priceIssue) {
            SalesUnitsPriceIssueFilter.all => SalesUnitsKeys.filterMissingPrice,
            SalesUnitsPriceIssueFilter.missingPrice =>
              SalesUnitsKeys.filterMissingPrice,
            SalesUnitsPriceIssueFilter.belowCost =>
              SalesUnitsKeys.filterBelowCost,
            SalesUnitsPriceIssueFilter.missingCost =>
              SalesUnitsKeys.filterMissingCost,
            SalesUnitsPriceIssueFilter.noRate => SalesUnitsKeys.filterNoRate,
            SalesUnitsPriceIssueFilter.priceAlerts =>
              SalesUnitsKeys.filterPriceAlerts,
          };
          filters.add(
            FilterBarFilter(
              id: 'priceIssue',
              label: SalesUnitsKeys.tabPrice,
              value: label.tr(context: context),
              onRemove: () => controller.setPriceIssueFilter(
                SalesUnitsPriceIssueFilter.all,
              ),
            ),
          );
        }
        break;
      case SalesUnitsTab.barcode:
        if (query.barcodePresence != SalesUnitsBarcodePresenceFilter.all) {
          filters.add(
            FilterBarFilter(
              id: 'barcodePresence',
              label: SalesUnitsKeys.tabBarcode,
              value: SalesUnitsKeys.filterNoBarcode.tr(context: context),
              onRemove: () => controller.setBarcodePresenceFilter(
                SalesUnitsBarcodePresenceFilter.all,
              ),
            ),
          );
        }
        if (query.barcodeSource != SalesUnitsBarcodeSourceFilter.all) {
          final label =
              query.barcodeSource == SalesUnitsBarcodeSourceFilter.factory
              ? SalesUnitsKeys.sourceFactory
              : SalesUnitsKeys.sourceInternal;
          filters.add(
            FilterBarFilter(
              id: 'barcodeSource',
              label: SalesUnitsKeys.filterBarcodeSource,
              value: label.tr(context: context),
              onRemove: () => controller.setBarcodeSourceFilter(
                SalesUnitsBarcodeSourceFilter.all,
              ),
            ),
          );
        }
        if (query.barcodeType != null) {
          filters.add(
            FilterBarFilter(
              id: 'barcodeType',
              label: SalesUnitsKeys.filterBarcodeEncoding,
              value: query.barcodeType!,
              onRemove: () => controller.setBarcodeTypeFilter(null),
            ),
          );
        }
        break;
      case SalesUnitsTab.quantity:
        if (query.quantity != SalesUnitsQuantityFilter.all) {
          final label = query.quantity == SalesUnitsQuantityFilter.outOfStock
              ? SalesUnitsKeys.filterOutOfStock
              : SalesUnitsKeys.filterInStock;
          filters.add(
            FilterBarFilter(
              id: 'quantity',
              label: SalesUnitsKeys.availableQtyColumn,
              value: label.tr(context: context),
              onRemove: () =>
                  controller.setQuantityFilter(SalesUnitsQuantityFilter.all),
            ),
          );
        }
        break;
      case SalesUnitsTab.print:
      case SalesUnitsTab.summary:
        break;
    }
    for (final tab in controller.inactiveFilterTabs) {
      final AppKey label = switch (tab) {
        SalesUnitsTab.summary => SalesUnitsKeys.tabSummary,
        SalesUnitsTab.variants => SalesUnitsKeys.tabVariants,
        SalesUnitsTab.price => SalesUnitsKeys.tabPrice,
        SalesUnitsTab.barcode => SalesUnitsKeys.tabBarcode,
        SalesUnitsTab.quantity => SalesUnitsKeys.tabQuantity,
        SalesUnitsTab.print => SalesUnitsShellKeys.primaryLabels,
      };
      filters.add(
        FilterBarFilter(
          id: 'inactive-${tab.name}',
          label: SalesUnitsKeys.filterNotApplied,
          value: label.tr(context: context),
          onRemove: () => controller.clearInactiveFilters(tab),
        ),
      );
    }
    return filters;
  }

  static List<FilterBarSortOption> sortOptions(
    SalesUnitsTab tab,
    bool canViewCosts,
  ) {
    final keys = SalesUnitsSortKeys.allowedFor(tab, canViewCosts: canViewCosts);
    final labels = <String, AppKey>{
      SalesUnitsSortKeys.color: SalesUnitsKeys.sortColor,
      SalesUnitsSortKeys.size: SalesUnitsKeys.sortSize,
      SalesUnitsSortKeys.sku: SalesUnitsKeys.sortSku,
      SalesUnitsSortKeys.status: SalesUnitsKeys.sortStatus,
      SalesUnitsSortKeys.draftsFirst: SalesUnitsKeys.sortDraftsFirst,
      SalesUnitsSortKeys.price: SalesUnitsKeys.sortPrice,
      SalesUnitsSortKeys.margin: SalesUnitsKeys.sortMargin,
      SalesUnitsSortKeys.cost: SalesUnitsKeys.sortCost,
      SalesUnitsSortKeys.missingFirst: SalesUnitsKeys.sortMissingFirst,
      SalesUnitsSortKeys.lowestFirst: SalesUnitsKeys.sortLowestFirst,
    };
    return [
      for (final key in keys)
        FilterBarSortOption(key: key, label: labels[key]!),
    ];
  }

  static List<FilterBarSort> defaultSorts(SalesUnitsTab tab) => switch (tab) {
    SalesUnitsTab.variants => const [
      FilterBarSort(SalesUnitsSortKeys.draftsFirst, true),
    ],
    SalesUnitsTab.barcode => const [
      FilterBarSort(SalesUnitsSortKeys.missingFirst, true),
    ],
    SalesUnitsTab.quantity => const [
      FilterBarSort(SalesUnitsSortKeys.lowestFirst, true),
    ],
    _ => const [],
  };
}
