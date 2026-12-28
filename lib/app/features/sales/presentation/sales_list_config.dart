import 'package:dartz/dartz.dart' show Unit;
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_list_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_filters.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_results.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_invoice_scan.dart';

CrudListConfig<SalesHistoryRow, SalesQuery, SalesListCubit, Unit>
salesListConfig({
  required bool returns,
  required ValueChanged<int> selectTab,
  SalesPosEntry? pos,
}) => CrudListConfig(
  screenId: returns ? 'sales.returns' : 'sales.history',
  titleKey: switch (pos?.findingReturn) {
    true => SalesKeys.findInvoiceForReturn,
    false => SalesKeys.shiftSales,
    null => SalesKeys.sales,
  },
  manageAccess: SalesRoutes.view,
  searchHintKey: returns ? SalesKeys.searchReturn : SalesKeys.searchInvoice,
  addLabelKey: SalesKeys.newReturn,
  createCubit: () => SalesListCubit(
    sl<SalesRepository>(),
    sl<FlashMessages>(),
    returns: returns,
    scope: {
      if (pos != null)
        SalesFilter.branch: (
          id: pos.branchId.toString(),
          label: pos.branchName,
        ),
      if (pos?.sessionId case final id?)
        SalesFilter.session: (id: id.toString(), label: pos!.sessionLabel!),
    },
  ),
  rowId: (row) => row.id,
  itemLabel: (row) => row.number,
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  toolbarViewSelector: pos?.findingReturn == true
      ? null
      : (_) => AppTabs(
          tabs: const [
            AppTab.selector(label: SalesKeys.invoices),
            AppTab.selector(label: SalesKeys.returns),
          ],
          selectedIndex: returns ? 1 : 0,
          onChanged: selectTab,
        ),
  extraToolbarActions: returns
      ? null
      : (slot) => [
          SalesInvoiceScanAction(
            query: slot.state.query,
            pos: pos,
            isPageActive: () => !slot.cubit.isClosed,
          ),
        ],
  breadcrumb: (_) => AppBreadcrumb(
    items: [
      const AppBreadcrumbItem(label: SalesKeys.sales),
      if (pos != null) AppBreadcrumbItem.text(label: pos.branchName),
      if (pos?.sessionLabel case final label?)
        AppBreadcrumbItem.text(label: label),
    ],
  ),
  statsBuilder: (slot) => ListQueryStats<SalesKeys>(
    requestKey: (slot.cubit, slot.state.query.withSize(1)),
    refreshing: slot.state.isRefreshing,
    items: [
      StatItem(
        labelKey: returns ? SalesKeys.cash : SalesKeys.invoices,
        value: null,
        icon: AppIcons.sale,
        tone: AppBadgeTone.neutral,
      ),
      StatItem(
        labelKey: returns ? SalesKeys.credit : SalesKeys.hasReturn,
        value: null,
        icon: AppIcons.undo,
        tone: AppBadgeTone.neutral,
      ),
    ],
    loadCounts: () => slot.cubit.counts(slot.state.query),
  ),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: SalesKeys.date),
      FilterBarSortOption(key: 'amount', label: SalesKeys.amount),
    ],
    current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
    tableKey: (query) => query.sort.name,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) {
      final current = sorts.firstOrNull;
      cubit.apply(
        cubit.state.query.withSort(
          current == null
              ? SalesSort.date
              : SalesSort.values.byName(current.key),
          current?.ascending ?? false,
        ),
      );
    },
    applyTable: (cubit, sort) => cubit.apply(
      cubit.state.query.withSort(
        SalesSort.values.byName(sort.key),
        sort.ascending,
      ),
    ),
  ),
  filterControls: salesFilters,
  activeFilters: salesFilterChips,
  onPageSizeChanged: (cubit, size) =>
      cubit.apply(cubit.state.query.withSize(size)),
  dataSection: (data) => SalesResults(
    data: data,
    returns: returns,
    findingReturn: pos?.findingReturn ?? false,
  ),
);
