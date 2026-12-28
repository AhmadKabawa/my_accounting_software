import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/domain/report_scope.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';
import 'package:accounting_software/app/features/reports/presentation/report_filters.dart';
import 'package:accounting_software/app/features/reports/presentation/report_data_section.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_cubit.dart';

typedef ReportSlot = CrudSlotContext<ReportRow, ReportQuery, ReportsCubit>;

CrudListConfig<ReportRow, ReportQuery, ReportsCubit, PagedMutationKind>
reportsListConfig(ReportsCubit Function() createCubit) => CrudListConfig(
  screenId: 'reports.center',
  titleKey: ReportKeys.title,
  manageAccess: ReportScope.read,
  searchHintKey: ReportKeys.search,
  addLabelKey: ReportKeys.title,
  createCubit: createCubit,
  rowId: (row) => row.identity,
  itemLabel: (row) => row.dimension,
  capabilities: const CrudCapabilities(
    showAddAction: false, showRowActions: false, duplicate: false, bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'dimension', label: ReportKeys.dimension),
      FilterBarSortOption(key: 'currency', label: ReportKeys.currency),
    ],
    maxSorts: 1,
    current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
    tableKey: (query) => query.sort.name,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) => cubit.setQuery(cubit.state.query.copyWith(
      page: 1,
      sort: sorts.isEmpty ? ReportSort.dimension : ReportSort.values.byName(sorts.first.key),
      ascending: sorts.isEmpty || sorts.first.ascending,
    )),
    applyTable: (cubit, sort) => cubit.setQuery(cubit.state.query.copyWith(
      page: 1, sort: ReportSort.values.byName(sort.key), ascending: sort.ascending,
    )),
  ),
  statsBuilder: _stats,
  toolbarViewSelector: (slot) {
    final types = slot.cubit.scope.types;
    return AppTabs(
      tabs: [for (final type in types) AppTab.selector(label: _label(type))],
      selectedIndex: types.indexOf(slot.state.query.type),
      onChanged: (index) => slot.cubit.setType(types[index]),
    );
  },
  headerExtras: (slot) => [
    const AppText(ReportKeys.scope),
    if (!slot.state.query.isValuation)
      AppText.raw(
        '${slot.state.query.from.toIso8601String().split('T').first} – '
        '${slot.state.query.through.toIso8601String().split('T').first}',
      ),
    AppText(switch (slot.state.query.type) {
      ReportType.sales => ReportKeys.salesBasis,
      ReportType.valuation => ReportKeys.valuationBasis,
      ReportType.profit => ReportKeys.profitBasis,
    }),
  ],
  filterControls: reportFilters,
  activeFilters: reportFilterChips,
  onPageSizeChanged: (cubit, size) => cubit.setQuery(
    cubit.state.query.copyWith(page: 1, pageSize: size),
  ),
  breadcrumb: (_) => const AppBreadcrumb(items: [
    AppBreadcrumbItem(label: NavKeys.accounting),
    AppBreadcrumbItem(label: ReportKeys.title),
  ]),
  dataSection: reportDataSection,
);

ReportKeys _label(ReportType type) => switch (type) {
  ReportType.sales => ReportKeys.sales,
  ReportType.valuation => ReportKeys.valuation,
  ReportType.profit => ReportKeys.profit,
};

Widget _stats(ReportSlot slot) {
  final result = slot.state.result;
  final page = result is ReportPageResult ? result : null;
  return ListStatsBar<ReportType>.standard(
    items: [
      StatItem(labelKey: ReportKeys.groups, value: page?.totalCount.toString(),
        icon: AppIcons.reports, tone: AppBadgeTone.info),
      StatItem(labelKey: ReportKeys.incompleteGroups, value: page?.incompleteCount.toString(),
        icon: AppIcons.warning, tone: AppBadgeTone.warning),
    ],
    selected: null, onSelected: null, loading: slot.state.isInitialLoading,
  );
}
