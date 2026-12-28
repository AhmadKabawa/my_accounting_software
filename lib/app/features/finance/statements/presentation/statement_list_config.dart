import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/routing/balances_routes.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';
import '../domain/party_statement.dart';
import '../domain/statement_access.dart';
import '../domain/statement_query.dart';
import 'statement_keys.dart';
import 'statement_list_cubit.dart';
import 'statement_data_section.dart';
import 'statement_header.dart';
import 'statement_export_actions.dart';
import 'statement_totals.dart';

typedef _Slot =
    CrudSlotContext<StatementMovement, StatementQuery, StatementListCubit>;

CrudListConfig<
  StatementMovement,
  StatementQuery,
  StatementListCubit,
  PagedMutationKind
>
statementListConfig(
  StatementListCubit Function() createCubit,
) => CrudListConfig(
  screenId: 'finance.statement',
  titleKey: StatementKeys.title,
  manageAccess: StatementAccess.read,
  searchHintKey: StatementKeys.search,
  addLabelKey: StatementKeys.title,
  createCubit: createCubit,
  rowId: (row) => row.entry.id,
  itemLabel: (row) => row.entry.documentNumber ?? '',
  capabilities: const CrudCapabilities(
    showCount: false,
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: StatementKeys.date),
      FilterBarSortOption(key: 'amount', label: StatementKeys.amount),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: sorts.isEmpty
            ? StatementSort.date
            : StatementSort.values.byName(sorts.first.key),
        ascending: sorts.isEmpty || sorts.first.ascending,
      ),
    ),
    applyTable: (cubit, sort) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: StatementSort.values.byName(sort.key),
        ascending: sort.ascending,
      ),
    ),
  ),
  statsBuilder: (slot) => Column(
    children: [
      StatementHeader(
        party: slot.cubit.party,
        access: slot.cubit.access,
        currencyId: slot.state.query.currencyId,
        onChanged: slot.cubit.refresh,
      ),
      statementTotals(slot.context, slot.cubit),
      StatementExportActions(cubit: slot.cubit),
    ],
  ),
  toolbarViewSelector: (slot) => AppTabs(
    selectedIndex: slot.cubit.currencies.indexWhere(
      (c) => c.id == slot.state.query.currencyId,
    ),
    tabs: [
      for (final c in slot.cubit.currencies)
        AppTab.selector(label: _CurrencyLabel(c.code)),
    ],
    onChanged: (index) => slot.cubit.setQuery(
      slot.state.query.copyWith(
        page: 1,
        currencyId: slot.cubit.currencies[index].id,
      ),
    ),
  ),
  headerExtras: (slot) => [
    const AppText(StatementKeys.scoped),
    const AppText(StatementKeys.nativeOnly),
    if (!slot.state.query.showRunning)
      const AppText(StatementKeys.runningHidden),
  ],
  filterControls: _filters,
  activeFilters: (slot) => [
    if (slot.state.query.period != StatementPeriod.thisMonth(DateTime.now()))
      FilterBarFilter(
        id: 'period',
        label: StatementKeys.period,
        value:
            '${DateOnly.format(slot.context, slot.state.query.period.start)} – ${DateOnly.format(slot.context, slot.state.query.period.through)}',
        onRemove: () => slot.cubit.setQuery(
          slot.state.query.copyWith(
            page: 1,
            period: StatementPeriod.thisMonth(DateTime.now()),
          ),
        ),
      ),
    if (slot.state.query.type != null)
      FilterBarFilter(
        id: 'type',
        label: StatementKeys.type,
        value: StatementKeys.entryType(
          slot.state.query.type!,
        ).tr(context: slot.context),
        onRemove: () => slot.cubit.setQuery(
          slot.state.query.copyWith(page: 1, clearType: true),
        ),
      ),
  ],
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  breadcrumb: (context) => FinanceBreadcrumb(
    section: BalanceKeys.title,
    parentName: context.read<StatementListCubit>().party.name,
    onSectionTap: () => context.go(BalancesRoutes.balances.path),
  ),
  dataSection: statementDataSection,
);

List<Widget> _filters(_Slot slot) {
  final q = slot.state.query;
  return [
    AppDateRangeField(
      label: StatementKeys.period,
      value: DateTimeRange(start: q.period.start, end: q.period.through),
      onChanged: (range) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          period: range == null
              ? StatementPeriod.thisMonth(DateTime.now())
              : StatementPeriod(range.start, range.end),
        ),
      ),
    ),
    CoreEntityPickerField<String>(
      label: StatementKeys.type.tr(context: slot.context),
      selected: q.type == null ? const [] : [q.type!],
      options: [
        for (final type in [
          'OPENING',
          'SALE',
          'SALE_RETURN',
          'PURCHASE',
          'PURCHASE_RETURN',
          'PAYMENT',
          'ADVANCE',
          'ADJUSTMENT',
        ])
          AppEntityOption(
            value: type,
            label: StatementKeys.entryType(type).tr(context: slot.context),
          ),
      ],
      onChanged: (values) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          type: values.firstOrNull,
          clearType: values.isEmpty,
        ),
      ),
    ),
  ];
}

class _CurrencyLabel implements AppKey {
  const _CurrencyLabel(this.value);
  final String value;
  @override
  String get key => value;
  @override
  String get ar => value;
  @override
  String get en => value;
}
