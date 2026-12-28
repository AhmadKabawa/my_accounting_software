import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_account_picker.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_screen.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_rows.dart';

enum TransferFilter { all, draft, posted, reversed, cancelled }
TransferStatus? _status(TransferFilter filter) => filter == TransferFilter.all
    ? null : TransferStatus.values.byName(filter.name);
TransferFilter _filter(TransferQuery query) => query.status == null
    ? TransferFilter.all : TransferFilter.values.byName(query.status!.name);
AppKey _label(TransferFilter filter) => _status(filter) == null
    ? MoneyTransferKeys.all : transferStatusKey(_status(filter)!);
void _select(TransferListCubit cubit, TransferFilter filter) => cubit.setQuery(
  cubit.state.query.copyWith(page: 1, status: _status(filter), clearStatus: filter == TransferFilter.all),
);

CrudListConfig<MoneyTransfer, TransferQuery, TransferListCubit, PagedMutationKind>
transferListConfig(TransferListCubit Function() createCubit) => CrudListConfig(
  screenId: 'finance.transfers', titleKey: MoneyTransferKeys.title,
  manageAccess: Permissions.finance.manage,
  searchHintKey: MoneyTransferKeys.search, addLabelKey: MoneyTransferKeys.create,
  createCubit: createCubit,
  rowId: (row) => row.id, itemLabel: (row) => row.id.toString(),
  capabilities: const CrudCapabilities(duplicate: false, bulkSelection: false, showRowActions: false),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onAdd: (context) async {
    final cubit = context.read<TransferListCubit>();
    await showTransferEditor(context, cubit.repository, cubit.access);
    if (!cubit.isClosed) await cubit.refresh();
  },
  sort: CrudSortConfig(
    maxSorts: 1,
    options: const [
      FilterBarSortOption(key: 'date', label: MoneyTransferKeys.date),
      FilterBarSortOption(key: 'sent', label: MoneyTransferKeys.sent),
    ],
    current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
    tableKey: (query) => query.sort.name,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) {
      if (sorts.isNotEmpty) cubit.setQuery(cubit.state.query.copyWith(page: 1,
        sort: TransferSort.values.byName(sorts.first.key), ascending: sorts.first.ascending));
    },
    applyTable: (cubit, sort) => cubit.setQuery(cubit.state.query.copyWith(page: 1,
      sort: TransferSort.values.byName(sort.key), ascending: sort.ascending)),
  ),
  filterControls: (slot) => [
    CoreEntityPickerField<TransferFilter>(
      label: MoneyTransferKeys.status.tr(context: slot.context), clearable: false,
      options: [for (final filter in TransferFilter.values)
        AppEntityOption(value: filter, label: _label(filter).tr(context: slot.context))],
      selected: [_filter(slot.state.query)],
      onChanged: (values) { if (values.isNotEmpty) _select(slot.cubit, values.first); },
    ),
    TransferAccountPicker(key: const ValueKey('transfer-from-filter'),
      repository: slot.cubit.repository, access: slot.cubit.access, label: MoneyTransferKeys.from,
      selectedId: slot.state.query.fromAccount,
      onChanged: (account) => slot.cubit.setQuery(slot.state.query.copyWith(
        page: 1, fromAccount: account?.id, clearFrom: account == null))),
    TransferAccountPicker(key: const ValueKey('transfer-to-filter'),
      repository: slot.cubit.repository, access: slot.cubit.access, label: MoneyTransferKeys.to,
      selectedId: slot.state.query.toAccount,
      onChanged: (account) => slot.cubit.setQuery(slot.state.query.copyWith(
        page: 1, toAccount: account?.id, clearTo: account == null))),
    AppDateRangeField(
      value: slot.state.query.start == null || slot.state.query.end == null ? null :
        DateTimeRange(start: slot.state.query.start!, end: slot.state.query.end!),
      onChanged: (range) => slot.cubit.setQuery(slot.state.query.copyWith(page: 1,
        start: range?.start, end: range?.end, clearDates: range == null)),
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.status != null)
      FilterBarFilter(id: 'status', label: MoneyTransferKeys.status,
        value: _label(_filter(slot.state.query)).tr(context: slot.context),
        onRemove: () => _select(slot.cubit, TransferFilter.all)),
    if (slot.state.query.fromAccount case final account?)
      FilterBarFilter(id: 'source', label: MoneyTransferKeys.from, value: account.toString(),
        onRemove: () => slot.cubit.setQuery(slot.state.query.copyWith(page: 1, clearFrom: true))),
    if (slot.state.query.toAccount case final account?)
      FilterBarFilter(id: 'destination', label: MoneyTransferKeys.to, value: account.toString(),
        onRemove: () => slot.cubit.setQuery(slot.state.query.copyWith(page: 1, clearTo: true))),
    if (slot.state.query.start != null)
      FilterBarFilter(id: 'dates', label: MoneyTransferKeys.date,
        value: MaterialLocalizations.of(slot.context).formatCompactDate(slot.state.query.start!),
        onRemove: () => slot.cubit.setQuery(slot.state.query.copyWith(page: 1, clearDates: true))),
  ],
  statsBuilder: (slot) {
    final query = slot.state.query.copyWith(clearStatus: true, page: 1);
    return ListQueryStats<TransferFilter>(
      requestKey: (query, slot.cubit.scope), refreshing: slot.state.isRefreshing,
      selected: _filter(slot.state.query), onSelected: (filter) => _select(slot.cubit, filter),
      loadCounts: () => Future.wait([
        slot.cubit.count(query),
        for (final status in [TransferStatus.draft, TransferStatus.posted, TransferStatus.reversed])
          slot.cubit.count(query.copyWith(status: status)),
      ]),
      items: const [
        StatItem(labelKey: MoneyTransferKeys.all, value: null, icon: AppIcons.stockTransfers,
          tone: AppBadgeTone.neutral, filter: TransferFilter.all),
        StatItem(labelKey: MoneyTransferKeys.draft, value: null, icon: AppIcons.edit,
          tone: AppBadgeTone.neutral, filter: TransferFilter.draft),
        StatItem(labelKey: MoneyTransferKeys.posted, value: null, icon: AppIcons.check,
          tone: AppBadgeTone.success, filter: TransferFilter.posted),
        StatItem(labelKey: MoneyTransferKeys.reversed, value: null, icon: AppIcons.info,
          tone: AppBadgeTone.neutral, filter: TransferFilter.reversed),
      ],
    );
  },
  headerExtras: (slot) => [if (!slot.canManage) const AppBadge(label: MoneyTransferKeys.readOnly)],
  breadcrumb: (_) => const TransferBreadcrumb(),
  onPageSizeChanged: (cubit, size) => cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  dataSection: transferRows,
);
