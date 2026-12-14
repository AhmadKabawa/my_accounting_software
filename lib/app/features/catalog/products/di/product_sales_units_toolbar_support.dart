import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';

abstract final class ProductSalesUnitsToolbarSupport {
static List<FilterBarFilter> activeFilters(
  BuildContext context,
  SalesUnitsViewController controller,
) {
  final query = controller.state.query;
  return [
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
        value: query.colorKey!,
        onRemove: () => controller.setColorFilter(null),
      ),
    if (query.sizeId != null)
      FilterBarFilter(
        id: 'size',
        label: SalesUnitsKeys.filterSize,
        value: query.sizeId.toString(),
        onRemove: () => controller.setSizeFilter(null),
      ),
    if (query.status != SalesUnitsStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: SalesUnitsKeys.filterStatus,
        value: query.status == SalesUnitsStatusFilter.active
            ? SalesUnitsKeys.statusActive.tr(context: context)
            : SalesUnitsKeys.statusInactive.tr(context: context),
        onRemove: () =>
            controller.setStatusFilter(SalesUnitsStatusFilter.all),
      ),
  ];
}

static List<FilterBarSortOption> sortOptions(
  SalesUnitsTab tab,
  bool canViewCosts,
) {
  final keys = SalesUnitsSortKeys.allowedFor(
    tab,
    canViewCosts: canViewCosts,
  );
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
