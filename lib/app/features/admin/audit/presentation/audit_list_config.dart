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
import '../domain/audit.dart';
import '../domain/audit_query.dart';
import './audit_keys.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import './audit_list_cubit.dart';
import './audit_detail.dart';
import './audit_filters.dart';

typedef _Slot = CrudSlotContext<AuditRecord, AuditQuery, AuditListCubit>;
CrudListConfig<AuditRecord, AuditQuery, AuditListCubit, PagedMutationKind>
auditListConfig(AuditListCubit Function() create) => CrudListConfig(
  screenId: 'audit.records',
  titleKey: AuditKeys.title,
  manageAccess: Permissions.audit.view,
  searchHintKey: AuditKeys.search,
  addLabelKey: AuditKeys.title,
  createCubit: create,
  rowId: (r) => r.id,
  itemLabel: (r) => r.label,
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],

  breadcrumb: (_) =>
      const AppBreadcrumb(items: [AppBreadcrumbItem(label: AuditKeys.title)]),
  statsBuilder: _stats,
  filterControls: (s) {
    final q = s.state.query;
    return [
      AuditFilters(query: q, apply: s.cubit.setQuery),
      AppDateRangeField(
        label: AuditKeys.date,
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
          label: AuditKeys.kind,
          value: AuditKeys.kindLabel(q.kind!).tr(context: s.context),
          onRemove: () => s.cubit.setQuery(q.change(kind: (null,))),
        ),
      if (q.user != null)
        FilterBarFilter(
          id: 'user',
          label: AuditKeys.value,
          value: q.user!,
          onRemove: () => s.cubit.setQuery(q.change(user: (null,))),
        ),
      if (q.entity != null)
        FilterBarFilter(
          id: 'entity',
          label: AuditKeys.entity,
          value: q.entity!,
          onRemove: () => s.cubit.setQuery(q.change(entity: (null,))),
        ),
      if (q.start != null)
        FilterBarFilter(
          id: 'date',
          label: AuditKeys.date,
          value:
              '${q.start!.toIso8601String().split("T").first} – ${q.end!.toIso8601String().split("T").first}',
          onRemove: () => s.cubit.setQuery(q.change(dates: (null, null))),
        ),
    ];
  },
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: AuditKeys.date),
      FilterBarSortOption(key: 'number', label: AuditKeys.number),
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
  const kinds = [null, 'CREATE', 'UPDATE', 'DELETE'];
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
          labelKey: v == null ? AuditKeys.all : AuditKeys.kindLabel(v),
          value: null,
          icon: AppIcons.checklist,
          filter: v ?? 'ALL',
          tone: AppBadgeTone.neutral,
        ),
    ],
    loadCounts: () => Future.wait([
      for (final v in kinds) s.cubit.count(base.change(kind: (v,))),
    ]),
  );
}

Widget _data(CrudDataContext<AuditRecord, AuditQuery, AuditListCubit> d) {
  Widget date(AuditRecord r) => AppDateText(value: r.date);
  Widget kind(AuditRecord r) => AppText(AuditKeys.kindLabel(r.kind));
  return CrudDataSection<AuditRecord, AuditQuery, AuditListCubit>(
    data: d,
    labels: const CrudLabels(edit: AuditKeys.title),
    icon: AppIcons.checklist,
    emptyTitleKey: AuditKeys.empty,
    emptyDescriptionKey: AuditKeys.description,
    noResultsTitleKey: AuditKeys.empty,
    noResultsDescriptionKey: AuditKeys.search,
    columns: [
      DataTableColumn(
        labelKey: AuditKeys.number,
        sortKey: 'number',
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => AppText.raw(r.label),
      ),
      DataTableColumn(labelKey: AuditKeys.kind, cellBuilder: (_, r) => kind(r)),
      DataTableColumn(
        labelKey: AuditKeys.date,
        sortKey: 'date',
        cellBuilder: (_, r) => date(r),
      ),
      DataTableColumn(
        labelKey: AuditKeys.value,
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
        openAudit(context, d.cubit, r);
      }
    },
  );
}
