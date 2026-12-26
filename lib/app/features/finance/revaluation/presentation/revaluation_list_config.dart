import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

import '../domain/revaluation.dart';
import '../domain/revaluation_query.dart';
import 'revaluation_keys.dart';
import 'revaluation_list_cubit.dart';
import 'revaluation_page.dart';
import 'revaluation_status.dart';

typedef _K = RevaluationKeys;
typedef _Slot =
    CrudSlotContext<RevaluationPeriod, RevaluationQuery, RevaluationListCubit>;

CrudListConfig<
  RevaluationPeriod,
  RevaluationQuery,
  RevaluationListCubit,
  PagedMutationKind
>
revaluationListConfig(RevaluationListCubit Function() create) => CrudListConfig(
  screenId: 'finance.revaluation',
  titleKey: _K.title,
  searchHintKey: _K.search,
  manageAccess: RevaluationPage.manage,
  addLabelKey: _K.draftAction,
  createCubit: create,
  rowId: (period) => period.id,
  itemLabel: (period) => period.label,
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  breadcrumb: (_) => const FinanceBreadcrumb(section: _K.title),
  filterControls: (_) => const [],
  activeFilters: (_) => const [],
  statsBuilder: _stats,
  onPageSizeChanged: (cubit, size) =>
      cubit.change(cubit.state.query.copyWith(page: 1, pageSize: size)),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'end', label: _K.endDate),
      FilterBarSortOption(key: 'name', label: _K.period),
      FilterBarSortOption(key: 'status', label: _K.status),
    ],
    maxSorts: 1,
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    apply: (c, sorts) =>
        _sort(c, sorts.firstOrNull?.key, sorts.firstOrNull?.ascending),
    applyTable: (c, sort) => _sort(c, sort.key, sort.ascending),
  ),
  dataSection: _data,
);

void _sort(RevaluationListCubit c, String? key, bool? ascending) => c.change(
  c.state.query.copyWith(
    page: 1,
    sort: RevaluationSort.values.byName(key ?? 'end'),
    ascending: ascending ?? false,
  ),
);

Widget _stats(_Slot slot) {
  final q = slot.state.query;
  return ListStatsBar<RevaluationStatus>.standard(
    loading: slot.state.status == PagedListStatus.loading,
    selected: q.filter,
    onSelected: slot.cubit.data?.exactCount == null
        ? null
        : (filter) => slot.cubit.change(
            q.copyWith(
              page: 1,
              filter: filter,
              clearFilter: filter == q.filter,
            ),
          ),
    items: [
      for (final (status, label, icon, tone) in const [
        (
          RevaluationStatus.draft,
          _K.draft,
          AppIcons.edit,
          AppBadgeTone.warning,
        ),
        (
          RevaluationStatus.posted,
          _K.posted,
          AppIcons.check,
          AppBadgeTone.success,
        ),
        (
          RevaluationStatus.reversed,
          _K.reversed,
          AppIcons.restartAlt,
          AppBadgeTone.info,
        ),
      ])
        StatItem(
          labelKey: label,
          value: slot.cubit.data?.statusCounts[status]?.toString(),
          icon: icon,
          tone: tone,
          filter: status,
        ),
    ],
  );
}

Widget _data(
  CrudDataContext<RevaluationPeriod, RevaluationQuery, RevaluationListCubit>
  data,
) {
  final columns = <(_K, String, Widget Function(RevaluationPeriod))>[
    (_K.period, 'name', (row) => AppText.raw(row.label)),
    (_K.endDate, 'end', (row) => AppDateText(value: row.end, dateOnly: true)),
    (_K.status, 'status', (row) => revaluationStatus(row.status)),
  ];
  return CrudDataSection<
    RevaluationPeriod,
    RevaluationQuery,
    RevaluationListCubit
  >(
    data: data,
    columns: [
      for (final (label, sort, cell) in columns)
        DataTableColumn(
          labelKey: label,
          sortKey: sort,
          cellBuilder: (_, row) => cell(row),
        ),
    ],
    labels: const CrudLabels(edit: _K.selectPeriod),
    icon: AppIcons.calendar,
    emptyTitleKey: _K.noPeriods,
    emptyDescriptionKey: _K.description,
    noResultsTitleKey: _K.noPeriods,
    noResultsDescriptionKey: _K.search,
    cardBuilder: (_, row) => AppDetailFields(
      fields: [
        for (final (label, _, cell) in columns)
          AppDetailField(label, cell(row)),
      ],
    ),
    onRowTap: (row) async {
      final path = Uri(
        path: FinanceRoutes.revaluation.path,
        queryParameters: {'period': '${row.id}'},
      );
      await data.context?.push(path.toString());
      if (!data.cubit.isClosed) await data.cubit.refresh();
    },
  );
}
