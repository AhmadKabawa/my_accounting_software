import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_data_section.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_picker_field.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

typedef _Slot = CrudSlotContext<BalanceRow, BalanceQuery, BalancesCubit>;

CrudListConfig<BalanceRow, BalanceQuery, BalancesCubit, PagedMutationKind>
balancesListConfig(BalancesCubit Function() createCubit) => CrudListConfig(
  screenId: 'finance.balances',
  titleKey: BalanceKeys.title,
  manageAccess: BalanceScope.readPermission,
  searchHintKey: BalanceKeys.search,
  addLabelKey: BalanceKeys.title,
  createCubit: createCubit,
  rowId: (row) => row.identity,
  itemLabel: (row) => row.name ?? '',
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  providersWrapper: (child) => BlocProvider(
    create: (_) => sl<CurrencyOptionsCubit>()..load(),
    child: child,
  ),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'name', label: BalanceKeys.name),
      FilterBarSortOption(key: 'currency', label: BalanceKeys.currency),
    ],
    maxSorts: 1,
    current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
    tableKey: (query) => query.sort.name,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: sorts.isEmpty
            ? BalanceSort.name
            : BalanceSort.values.byName(sorts.first.key),
        ascending: sorts.isEmpty || sorts.first.ascending,
      ),
    ),
    applyTable: (cubit, sort) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: BalanceSort.values.byName(sort.key),
        ascending: sort.ascending,
      ),
    ),
  ),
  statsBuilder: _balanceCounts,
  toolbarViewSelector: (slot) => AppTabs(
    selectedIndex: slot.state.query.tab.index,
    tabs: const [
      AppTab.selector(label: BalanceKeys.customers),
      AppTab.selector(label: BalanceKeys.suppliers),
      AppTab.selector(label: BalanceKeys.accounts),
    ],
    onChanged: (index) => slot.cubit.setTab(BalanceTab.values[index]),
  ),
  headerExtras: (slot) => [
    const AppText(BalanceKeys.scoped),
    AppText(
      slot.state.query.tab == BalanceTab.accounts
          ? BalanceKeys.accountSign
          : BalanceKeys.partySign,
    ),
  ],
  filterControls: _filters,
  activeFilters: _chips,
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  breadcrumb: (_) => const FinanceBreadcrumb(section: BalanceKeys.title),
  dataSection: balanceDataSection,
);

List<Widget> _filters(_Slot slot) {
  final query = slot.state.query;
  return [
    CurrencyPickerField(
      labelKey: BalanceKeys.currency,
      value: query.currencyId,
      activeOnly: false,
      onChanged: (id) => slot.cubit.setQuery(
        slot.cubit.state.query.copyWith(
          page: 1,
          currencyId: id,
          clearCurrency: id == null,
        ),
      ),
    ),
    CoreEntityPickerField<int>.fromSource(
      label: BalanceKeys.branch.tr(context: slot.context),
      selected: query.branchId == null ? const [] : [query.branchId!],
      source: EntityPickerSource<int>(
        canRead: slot.cubit.scope.verifiedUnrestricted,
        options: [
          AppEntityOption(
            value: 0,
            label: BalanceKeys.general.tr(context: slot.context),
          ),
          if (query.tab != BalanceTab.accounts)
            AppEntityOption(
              value: -1,
              label: BalanceKeys.anomaly.tr(context: slot.context),
            ),
          for (final branch in slot.cubit.scope.branches)
            AppEntityOption(
              value: branch.id,
              label: branch.name,
              code: branch.code,
            ),
        ],
      ),
      onChanged: (values) => slot.cubit.setQuery(
        slot.cubit.state.query.copyWith(
          page: 1,
          branchId: values.isEmpty ? null : values.single,
          clearBranch: values.isEmpty,
        ),
      ),
    ),
  ];
}

List<FilterBarFilter> _chips(_Slot slot) => [
  if (slot.state.query.currencyId != null)
    FilterBarFilter(
      id: 'currency',
      label: BalanceKeys.currency,
      value:
          slot.context
              .watch<CurrencyOptionsCubit>()
              .state
              .byId(slot.state.query.currencyId)
              ?.code ??
          CommonKeys.noValue.tr(context: slot.context),
      onRemove: () => slot.cubit.setQuery(
        slot.cubit.state.query.copyWith(page: 1, clearCurrency: true),
      ),
    ),
  if (slot.state.query.branchId != null)
    FilterBarFilter(
      id: 'branch',
      label: BalanceKeys.branch,
      value: _branchLabel(slot),
      onRemove: () => slot.cubit.setQuery(
        slot.cubit.state.query.copyWith(page: 1, clearBranch: true),
      ),
    ),
];

String _branchLabel(_Slot slot) {
  final id = slot.state.query.branchId;
  if (id == 0) return BalanceKeys.general.tr(context: slot.context);
  if (id == -1) return BalanceKeys.anomaly.tr(context: slot.context);
  for (final branch in slot.cubit.scope.branches) {
    if (branch.id == id) return branch.name;
  }
  return CommonKeys.noValue.tr(context: slot.context);
}

Widget _balanceCounts(_Slot slot) {
  final query = slot.state.query;
  return ListQueryStats<BalanceTab>(
    requestKey: (slot.cubit, query.search, query.branchId, query.currencyId),
    refreshing: slot.state.isRefreshing,
    selected: query.tab,
    onSelected: slot.cubit.setTab,
    items: const [
      StatItem(
        labelKey: BalanceKeys.customerRows,
        value: null,
        icon: AppIcons.customers,
        tone: AppBadgeTone.info,
        filter: BalanceTab.customers,
      ),
      StatItem(
        labelKey: BalanceKeys.supplierRows,
        value: null,
        icon: AppIcons.payment,
        tone: AppBadgeTone.info,
        filter: BalanceTab.suppliers,
      ),
      StatItem(
        labelKey: BalanceKeys.accountRows,
        value: null,
        icon: AppIcons.cash,
        tone: AppBadgeTone.info,
        filter: BalanceTab.accounts,
      ),
    ],
    loadCounts: () => slot.cubit.countRows(query),
  );
}
