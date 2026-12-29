import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import '../domain/costs_query.dart';
import '../domain/product_cost_list_repository.dart';
import 'cubit/costs_form_cubit.dart';
import 'cubit/costs_list_effect.dart';
import 'cubit/product_cost_list_cubit.dart';
import 'localization/costs_keys.dart';
import 'routing/costs_route_items.dart';
import 'widgets/cost_currency_filter.dart';
import 'widgets/product_cost_data_section.dart';

CrudListConfig<
  ProductCostRow,
  CostsQuery,
  ProductCostListCubit,
  CostsListEffect
>
productCostListConfig = CrudListConfig(
  screenId: 'pricing.costs',
  titleKey: CostsKeys.title,
  manageAccess: Permissions.costs.manage,
  searchHintKey: CostsKeys.searchHint,
  addLabelKey: CostsKeys.editCost,
  createCubit: () => sl<ProductCostListCubit>(),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  breadcrumb: (_) =>
      const AppBreadcrumb(items: [AppBreadcrumbItem(label: CostsKeys.title)]),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'updated_at', label: CostsKeys.updatedAt),
      FilterBarSortOption(key: 'product_name', label: CostsKeys.product),
    ],
    maxSorts: 1,
    current: (query) => [FilterBarSort(query.sort, query.ascending)],
    tableKey: (query) => query.sort,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) => cubit.setSort(
      sorts.firstOrNull?.key,
      sorts.firstOrNull?.ascending ?? false,
    ),
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  providersWrapper: (child) => BlocProvider(
    create: (_) => sl<CostsFormCubit>()..loadCurrencies(),
    child: child,
  ),
  statsBuilder: _costCounts,
  filterControls: (slot) => [
    CostCurrencyFilter(
      lookup: slot.context.read<CostsFormCubit>(),
      currencyId: slot.state.query.currencyId,
      onChanged: slot.cubit.setCurrency,
    ),
  ],
  activeFilters: (slot) {
    final currencyId = slot.state.query.currencyId;
    if (currencyId == null) return const [];
    final currencies = slot.context.watch<CostsFormCubit>().currencies;
    return [
      FilterBarFilter(
        id: 'currency',
        label: CostsKeys.currency,
        value:
            currencies
                .where((currency) => currency.id == currencyId)
                .firstOrNull
                ?.code ??
            '#$currencyId',
        onRemove: () => slot.cubit.setCurrency(null),
      ),
    ];
  },
  extraToolbarActions: (slot) => [
    AppIconButton(
      AppIcons.sale,
      tooltipKey: CostsKeys.historyTitle,
      onPressed: () => slot.context.push(CostsRoutes.history.path),
    ),
  ],
  headerExtras: (slot) => [
    if (!slot.context.watch<AccessCubit>().can(Permissions.costs.manage))
      const AppText(CostsKeys.readOnly),
  ],
  dataSection: (data) => ProductCostDataSection(data: data),
);

Widget _costCounts(
  CrudSlotContext<ProductCostRow, CostsQuery, ProductCostListCubit> slot,
) {
  final q = slot.state.query;
  final base = slot.context
      .watch<CostsFormCubit>()
      .currencies
      .where((currency) => currency.isBase)
      .firstOrNull
      ?.id;
  final filter = q.currencyId == null
      ? false
      : q.currencyId == base
      ? true
      : null;
  return ListQueryStats<bool>(
    requestKey: (slot.cubit, q.search, base),
    refreshing: slot.state.isRefreshing,
    selected: filter,
    items: const [
      StatItem(
        labelKey: CostsKeys.costedProducts,
        value: null,
        icon: AppIcons.sale,
        tone: AppBadgeTone.info,
        filter: false,
      ),
      StatItem(
        labelKey: CostsKeys.baseCurrencyCosts,
        value: null,
        icon: AppIcons.cash,
        tone: AppBadgeTone.neutral,
        filter: true,
      ),
    ],
    loadCounts: () => slot.cubit.productCounts(q, base),
    onSelected: (value) => slot.cubit.setCurrency(value ? base : null),
  );
}
