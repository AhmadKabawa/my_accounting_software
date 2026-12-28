import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_detail_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../domain/ledger_models.dart';
import '../../domain/ledger_query.dart';
import '../localization/ledger_keys.dart';
import 'ledger_access.dart';
import 'ledger_list_cubit.dart';
import 'ledger_list_filters.dart';
import 'ledger_widgets.dart';
import 'ledger_editors.dart';
import 'period_detail_dialog.dart';

typedef LedgerConfig<T> = CrudListConfig<T, LedgerQuery, LedgerListCubit<T>, PagedMutationKind>;

Widget branchText(JournalEntry row) => row.branchId == null ? const AppText(LedgerKeys.global) : ledgerText(row.branchName);
Widget dateText(DateTime? value) => value == null ? const AppText(LedgerKeys.restricted) : AppDateText(value: value, dateOnly: true);

LedgerConfig<JournalEntry> journalConfig(
  JournalListCubit Function() create, LedgerLookups lookups, void Function(LedgerQuery) onQuery,
) => CrudListConfig(
  screenId: 'accounting.journal', titleKey: LedgerKeys.journal,
  manageAccess: LedgerAccess.manage, searchHintKey: LedgerKeys.searchJournal,
  addLabelKey: LedgerKeys.readOnly, createCubit: create, rowId: (r) => r.id,
  itemLabel: (r) => r.number,
  capabilities: const CrudCapabilities(showCount: false, showAddAction: false, showRowActions: false, duplicate: false, bulkSelection: false),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  breadcrumb: (c) => ledgerBreadcrumb(c, LedgerKeys.journal),
  sort: ledgerSort(true),
  statsBuilder: (slot) => ledgerCounts(slot, journalStatuses),
  filterControls: (slot) => ledgerFilters(slot, true, lookups),
  activeFilters: (slot) => ledgerChips(slot, lookups),
  onQueryChanged: (_, q) => onQuery(q),
  onPageSizeChanged: (c, size) => c.setQuery(c.state.query.copyWith(page: 1, pageSize: size)),
  dataSection: (data) => CrudDataSection<JournalEntry, LedgerQuery, JournalListCubit>(
    data: data, labels: const CrudLabels(edit: LedgerKeys.detail),
    icon: AppIcons.checklist, emptyTitleKey: LedgerKeys.emptyJournal,
    emptyDescriptionKey: LedgerKeys.emptyDescription, noResultsTitleKey: LedgerKeys.noResults,
    noResultsDescriptionKey: LedgerKeys.clearFilters,
    columns: [
      DataTableColumn<JournalEntry>(labelKey: LedgerKeys.number, sortKey: 'number', priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => ledgerText(r.number)),
      DataTableColumn<JournalEntry>(labelKey: LedgerKeys.date, sortKey: 'date', cellBuilder: (_, r) => dateText(r.date)),
      DataTableColumn<JournalEntry>(labelKey: LedgerKeys.description, cellBuilder: (_, r) => ledgerText(r.description)),
      DataTableColumn<JournalEntry>(labelKey: LedgerKeys.period, cellBuilder: (_, r) => ledgerText(r.periodName)),
      DataTableColumn<JournalEntry>(labelKey: LedgerKeys.branch, cellBuilder: (_, r) => branchText(r)),
      DataTableColumn<JournalEntry>(labelKey: LedgerKeys.source, cellBuilder: (c, r) => ledgerText(sourceLabel(c, r.sourceType))),
      DataTableColumn<JournalEntry>(labelKey: LedgerKeys.status, cellBuilder: (_, r) => ledgerStatus(r.status.name.toUpperCase())),
    ],
    cardBuilder: (c, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, spacing: c.ui.spacing.sm,
      children: [
        AppText.raw(r.number, type: AppTextType.titleMedium),
        ledgerStatus(r.status.name.toUpperCase()),
        AppDetailFields(fields: [
          AppDetailField(LedgerKeys.date, dateText(r.date)),
          AppDetailField(LedgerKeys.description, ledgerText(r.description)),
          AppDetailField(LedgerKeys.period, ledgerText(r.periodName)),
          AppDetailField(LedgerKeys.branch, branchText(r)),
          AppDetailField(LedgerKeys.source, ledgerText(sourceLabel(c, r.sourceType))),
        ]),
      ],
    ),
    onRowTap: (row) async {
      await data.context?.push('/accounting/journal/${row.id}');
      if (!data.cubit.isClosed) await data.cubit.refresh();
    },
  ),
);

LedgerConfig<FiscalPeriod> periodConfig(
  PeriodListCubit Function() create, LedgerLookups lookups, void Function(LedgerQuery) onQuery,
  VoidCallback reloadLookups,
) => CrudListConfig(
  screenId: 'accounting.periods', titleKey: LedgerKeys.periods,
  manageAccess: LedgerAccess.manage, searchHintKey: LedgerKeys.searchPeriod,
  addLabelKey: LedgerKeys.generate, createCubit: create, rowId: (r) => r.id,
  itemLabel: (r) => r.label,
  capabilities: const CrudCapabilities(showCount: false, showRowActions: false, duplicate: false, bulkSelection: false),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  breadcrumb: (c) => ledgerBreadcrumb(c, LedgerKeys.periods),
  sort: ledgerSort(false), statsBuilder: (slot) => ledgerCounts(slot, periodStatuses),
  filterControls: (slot) => ledgerFilters(slot, false, lookups),
  activeFilters: (slot) => ledgerChips(slot, lookups),
  onQueryChanged: (_, q) => onQuery(q),
  onPageSizeChanged: (c, size) => c.setQuery(c.state.query.copyWith(page: 1, pageSize: size)),
  onAdd: (context) async {
    final cubit = context.read<PeriodListCubit>();
    await showGenerateYear(context, cubit);
    reloadLookups();
  },
  dataSection: (data) => CrudDataSection<FiscalPeriod, LedgerQuery, PeriodListCubit>(
    data: data, labels: const CrudLabels(edit: LedgerKeys.periodDetail),
    icon: AppIcons.checklist, emptyTitleKey: LedgerKeys.emptyPeriods,
    emptyDescriptionKey: LedgerKeys.emptyDescription, noResultsTitleKey: LedgerKeys.noResults,
    noResultsDescriptionKey: LedgerKeys.clearFilters,
    columns: [
      DataTableColumn<FiscalPeriod>(labelKey: LedgerKeys.periodName, sortKey: 'name', priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => ledgerText(r.label)),
      DataTableColumn<FiscalPeriod>(labelKey: LedgerKeys.start, sortKey: 'date', cellBuilder: (_, r) => dateText(r.start)),
      DataTableColumn<FiscalPeriod>(labelKey: LedgerKeys.end, cellBuilder: (_, r) => dateText(r.end)),
      DataTableColumn<FiscalPeriod>(labelKey: LedgerKeys.status, cellBuilder: (_, r) => ledgerStatus(r.status.name.toUpperCase())),
      DataTableColumn<FiscalPeriod>(labelKey: LedgerKeys.closer, cellBuilder: (_, r) => ledgerText(r.closedByName)),
      DataTableColumn<FiscalPeriod>(labelKey: LedgerKeys.closedAt, cellBuilder: (_, r) => r.closedAt == null ? const AppText(LedgerKeys.restricted) : AppDateText(value: r.closedAt!)),
    ],
    cardBuilder: (c, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, spacing: c.ui.spacing.sm,
      children: [AppText.raw(r.label, type: AppTextType.titleMedium),
        ledgerStatus(r.status.name.toUpperCase()), periodFields(r)],
    ),
    onRowTap: (row) async {
      final context = data.context;
      if (context == null) return;
      await showPeriodDetail(context, data.cubit, row.id);
      if (!data.cubit.isClosed) await data.cubit.refresh();
    },
  ),
);

Widget periodFields(FiscalPeriod period) => AppDetailFields(fields: [
  AppDetailField(LedgerKeys.start, dateText(period.start)),
  AppDetailField(LedgerKeys.end, dateText(period.end)),
  AppDetailField(LedgerKeys.closer, ledgerText(period.closedByName)),
  AppDetailField(LedgerKeys.closedAt, period.closedAt == null ? const AppText(LedgerKeys.restricted) : AppDateText(value: period.closedAt!)),
]);
