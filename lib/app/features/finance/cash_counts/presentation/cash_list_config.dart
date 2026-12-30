import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import '../domain/cash.dart';
import '../domain/cash_query.dart';
import './cash_keys.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';
import './cash_list_cubit.dart';
import './cash_detail.dart';
import './cash_account_filter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef _Slot =
    CrudSlotContext<CashCountRecord, CashCountQuery, CashCountListCubit>;
CrudListConfig<
  CashCountRecord,
  CashCountQuery,
  CashCountListCubit,
  PagedMutationKind
>
cashListConfig(CashCountListCubit Function() create) => CrudListConfig(
  screenId: 'cash.records',
  titleKey: CashCountKeys.title,
  manageAccess: Permissions.reconcile.cash,
  searchHintKey: CashCountKeys.search,
  addLabelKey: CashCountKeys.add,
  createCubit: create,
  rowId: (r) => r.id,
  itemLabel: (r) => r.label,
  capabilities: const CrudCapabilities(
    showAddAction: true,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onAdd: (context) =>
      openCashCount(context, context.read<CashCountListCubit>(), null),
  breadcrumb: (_) => const FinanceBreadcrumb(section: CashCountKeys.title),
  statsBuilder: _stats,
  filterControls: (s) {
    final q = s.state.query;
    return [
      CashAccountFilter(cubit: s.cubit, selected: q.accountId),
      AppDateRangeField(
        label: CashCountKeys.date,
        value: q.start == null
            ? null
            : DateTimeRange(start: q.start!, end: q.end!),
        onChanged: (v) => s.cubit.setQuery(q.change(dates: (v?.start, v?.end))),
      ),
    ];
  },
  activeFilters: (s) {
    final q = s.state.query;
    return [
      if (q.kind != null)
        FilterBarFilter(
          id: 'kind',
          label: CashCountKeys.kind,
          value: CashCountKeys.kindLabel(q.kind!).tr(context: s.context),
          onRemove: () => s.cubit.setQuery(q.change(kind: (null,))),
        ),

      if (q.accountId case final accountId?)
        FilterBarFilter(
          id: 'account',
          label: CashCountKeys.account,
          value: '#$accountId',
          onRemove: () => s.cubit.setQuery(q.change(accountId: (null,))),
        ),
      if (q.start != null)
        FilterBarFilter(
          id: 'date',
          label: CashCountKeys.date,
          value:
              '${q.start!.toIso8601String().split("T").first} – ${q.end!.toIso8601String().split("T").first}',
          onRemove: () => s.cubit.setQuery(q.change(dates: (null, null))),
        ),
    ];
  },
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: CashCountKeys.date),
      FilterBarSortOption(key: 'number', label: CashCountKeys.number),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort, q.ascending)],
    tableKey: (q) => q.sort,
    tableAscending: (q) => q.ascending,
    apply: (c, sorts) => c.setQuery(
      c.state.query.change(
        sort: sorts.isEmpty ? 'date' : sorts.first.key,
        ascending: sorts.firstOrNull?.ascending ?? false,
      ),
    ),
    applyTable: (c, sort) => c.setQuery(
      c.state.query.change(sort: sort.key, ascending: sort.ascending),
    ),
  ),
  onPageSizeChanged: (c, size) =>
      c.setQuery(c.state.query.change(pageSize: size)),
  dataSection: _data,
);

Widget _stats(_Slot s) {
  final q = s.state.query;
  final base = q.change(kind: (null,));
  const kinds = [null, 'DRAFT', 'POSTED'];
  return ListQueryStats<String>(
    requestKey: (s.cubit, base),
    refreshing: s.state.isRefreshing,
    selected: q.kind ?? 'ALL',
    onSelected: (v) => s.cubit.setQuery(
      q.change(kind: (v == 'ALL' || v == q.kind ? null : v,)),
    ),
    items: [
      for (final v in kinds)
        StatItem(
          labelKey: v == null ? CashCountKeys.all : CashCountKeys.kindLabel(v),
          value: null,
          icon: AppIcons.cash,
          filter: v ?? 'ALL',
          tone: AppBadgeTone.neutral,
        ),
    ],
    loadCounts: () => Future.wait([
      for (final v in kinds) s.cubit.count(base.change(kind: (v,))),
    ]),
  );
}

Widget _data(
  CrudDataContext<CashCountRecord, CashCountQuery, CashCountListCubit> d,
) {
  Widget date(CashCountRecord r) => AppDateText(value: r.date);
  Widget kind(CashCountRecord r) => AppText(CashCountKeys.kindLabel(r.kind));
  return CrudDataSection<CashCountRecord, CashCountQuery, CashCountListCubit>(
    data: d,
    labels: const CrudLabels(edit: CashCountKeys.title),
    icon: AppIcons.cash,
    emptyTitleKey: CashCountKeys.empty,
    emptyDescriptionKey: CashCountKeys.description,
    noResultsTitleKey: CashCountKeys.empty,
    noResultsDescriptionKey: CashCountKeys.search,
    columns: [
      DataTableColumn(
        labelKey: CashCountKeys.number,
        sortKey: 'number',
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => AppText.raw(r.label),
      ),
      DataTableColumn(
        labelKey: CashCountKeys.kind,
        cellBuilder: (_, r) => kind(r),
      ),
      DataTableColumn(
        labelKey: CashCountKeys.date,
        sortKey: 'date',
        cellBuilder: (_, r) => date(r),
      ),
      DataTableColumn(
        labelKey: CashCountKeys.value,
        numeric: true,
        cellBuilder: (_, r) => AppText.raw(r.summary),
      ),
    ],
    cardBuilder: (_, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(r.label),
        kind(r),
        date(r),
        AppText.raw(r.summary),
      ],
    ),
    onRowTap: (r) {
      if (d.context case final context?) {
        openCashCount(context, d.cubit, r);
      }
    },
  );
}
