import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:flutter/material.dart';
import '../../domain/ledger_models.dart';
import '../../domain/ledger_query.dart';
import '../localization/ledger_keys.dart';
import 'ledger_list_cubit.dart';
import 'ledger_widgets.dart';

typedef LedgerSlot<T> = CrudSlotContext<T, LedgerQuery, LedgerListCubit<T>>;

class LedgerLookups {
  const LedgerLookups(this.periods, {this.loading = false, this.error, this.retry});
  final List<FiscalPeriod> periods;
  final bool loading;
  final AppKey? error;
  final VoidCallback? retry;
}

const journalStatuses = ['POSTED', 'REVERSED', 'DRAFT'];
const periodStatuses = ['OPEN', 'CLOSED', 'LOCKED'];

CrudSortConfig<LedgerQuery, LedgerListCubit<T>> ledgerSort<T>(bool journal) =>
  CrudSortConfig(
    options: [
      FilterBarSortOption(key: 'date', label: journal ? LedgerKeys.date : LedgerKeys.start),
      FilterBarSortOption(key: journal ? 'number' : 'name', label: journal ? LedgerKeys.number : LedgerKeys.periodName),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name, tableAscending: (q) => q.ascending,
    apply: (c, sorts) => c.setQuery(c.state.query.copyWith(
      page: 1, sort: LedgerSort.values.where((s) => s.name == sorts.firstOrNull?.key).firstOrNull ?? LedgerSort.date,
      ascending: sorts.firstOrNull?.ascending ?? false,
    )),
    applyTable: (c, s) => c.setQuery(c.state.query.copyWith(
      page: 1, sort: LedgerSort.values.byName(s.key), ascending: s.ascending,
    )),
  );

Widget ledgerCounts<T>(LedgerSlot<T> slot, List<String> statuses) {
  final q = slot.state.query;
  final scope = q.copyWith(status: null, page: 1, pageSize: 1);
  return ListQueryStats<String>(
    requestKey: (slot.cubit, scope),
    refreshing: slot.state.isRefreshing,
    selected: q.status ?? 'ALL',
    items: [
      for (final status in ['ALL', ...statuses])
        StatItem(labelKey: LedgerKeys.statusKey(status), value: null,
          icon: AppIcons.checklist, tone: AppBadgeTone.info, filter: status),
    ],
    loadCounts: () => slot.cubit.counts(scope, [null, ...statuses]),
    onSelected: (status) => slot.cubit.setQuery(q.copyWith(page: 1, status: status == 'ALL' ? null : status)),
  );
}

List<Widget> ledgerFilters<T>(LedgerSlot<T> slot, bool journal, LedgerLookups lookups) {
  final q = slot.state.query;
  final c = slot.cubit;
  final context = slot.context;
  final branches = c.access.state.snapshot?.viewableBranches ?? [];
  Widget picker<V>(AppKey label, V? value, List<AppEntityOption<V>> options,
      ValueChanged<V?> update, {bool lookup = false}) =>
    CoreEntityPickerField<V>(
      label: label.tr(context: context),
      selected: value == null ? [] : [value], options: options,
      onChanged: (values) => update(values.firstOrNull),
      enabled: !lookup || (!lookups.loading && lookups.error == null),
      isLoading: lookup && lookups.loading,
      loadError: lookup ? lookups.error?.tr(context: context) : null,
      onRetry: lookup ? lookups.retry : null,
      unknownItemLabel: LedgerKeys.restricted.tr(context: context),
    );
  return [
    if (journal) ...[
      AppDateRangeField.openEnded(start: q.start, end: q.end,
        onDatesChanged: (start, end) => c.setQuery(q.copyWith(page: 1, start: start, end: end))),
      picker<int>(LedgerKeys.period, q.periodId, [
        for (final row in lookups.periods) AppEntityOption(value: row.id, label: row.label),
      ], (id) => c.setQuery(q.copyWith(page: 1, periodId: id)), lookup: true),
      picker<int>(LedgerKeys.branch, q.branchId, [
        AppEntityOption(value: 0, label: LedgerKeys.global.tr(context: context)),
        for (final row in branches) AppEntityOption(value: row.id, label: row.name),
      ], (id) => c.setQuery(q.copyWith(page: 1, branchId: id))),
      picker<String>(LedgerKeys.source, q.source, [
        for (final source in journalSourceTypes) AppEntityOption(value: source, label: sourceLabel(context, source)),
      ], (source) => c.setQuery(q.copyWith(page: 1, source: source))),
    ] else
      picker<int>(LedgerKeys.year, q.year, [
        for (final year in {for (final period in lookups.periods) period.start.year, if(q.year != null) q.year!})
          AppEntityOption(value: year, label: '$year'),
      ], (year) => c.setQuery(q.copyWith(page: 1, year: year)), lookup: true),
    picker<String>(LedgerKeys.status, q.status, [
      for (final status in journal ? journalStatuses : periodStatuses)
        AppEntityOption(value: status, label: LedgerKeys.statusKey(status).tr(context: context)),
    ], (status) => c.setQuery(q.copyWith(page: 1, status: status))),
  ];
}

List<FilterBarFilter> ledgerChips<T>(LedgerSlot<T> slot, LedgerLookups lookups) {
  final q = slot.state.query;
  final c = slot.cubit;
  final context = slot.context;
  final branches = c.access.state.snapshot?.viewableBranches ?? [];
  final unavailable = LedgerKeys.restricted.tr(context: context);
  FilterBarFilter chip(String id, AppKey label, String value, LedgerQuery next) =>
    FilterBarFilter(id: id, label: label, value: value, onRemove: () => c.setQuery(next.copyWith(page: 1)));
  return [
    if (q.search.trim().isNotEmpty) chip('q', LedgerKeys.search, q.search, q.copyWith(search: '')),
    if (q.status != null) chip('status', LedgerKeys.status, LedgerKeys.statusKey(q.status!).tr(context: context), q.copyWith(status: null)),
    if (q.periodId != null) chip('period', LedgerKeys.period, lookups.periods.where((p) => p.id == q.periodId).firstOrNull?.label ?? unavailable, q.copyWith(periodId: null)),
    if (q.branchId != null) chip('branch', LedgerKeys.branch, q.branchId == 0 ? LedgerKeys.global.tr(context: context) : branches.where((b) => b.id == q.branchId).firstOrNull?.name ?? unavailable, q.copyWith(branchId: null)),
    if (q.source != null) chip('source', LedgerKeys.source, sourceLabel(context, q.source), q.copyWith(source: null)),
    if (q.year != null) chip('year', LedgerKeys.year, '${q.year}', q.copyWith(year: null)),
    if (q.start != null) chip('from', LedgerKeys.start, ledgerDate(q.start!), q.copyWith(start: null)),
    if (q.end != null) chip('to', LedgerKeys.end, ledgerDate(q.end!), q.copyWith(end: null)),
  ];
}
