import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_bar.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_list_actions.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_data_section.dart';

CrudListConfig<
  FinanceMasterRow,
  FinanceMasterQuery,
  FinanceMasterCubit,
  PagedMutationKind
> config(
  FinanceMasterCubit Function() createCubit,
  FinanceMasterKind initialKind,
) => CrudListConfig(
  screenId: 'finance.categories-reasons',
  titleKey: FinanceMasterKeys.title,
  manageAccess: Permission.anyOf([
    Permissions.finance.manage,
    Permissions.accounting.manage,
  ]),
  searchHintKey: FinanceMasterKeys.search,
  addLabelKey: FinanceMasterKeys.add,
  addLabelKeyForQuery: (query) => query.kind ==
          FinanceMasterKind.expenseCategory
      ? FinanceMasterKeys.addCategory
      : FinanceMasterKeys.addReason,
  searchHintKeyForQuery: (query) => query.kind ==
          FinanceMasterKind.expenseCategory
      ? FinanceMasterKeys.searchCategories
      : FinanceMasterKeys.searchReasons,
  createCubit: createCubit,
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: CrudSortConfig(
    optionsForQuery: (query) => [
      FilterBarSortOption(
        key: FinanceMasterSort.name.name,
        label: FinanceMasterKeys.name,
      ),
      FilterBarSortOption(
        key: FinanceMasterSort.code.name,
        label: FinanceMasterKeys.code,
      ),
      FilterBarSortOption(
        key: FinanceMasterSort.status.name,
        label: FinanceMasterKeys.status,
      ),
      if (query.kind == FinanceMasterKind.paymentReason)
        FilterBarSortOption(
          key: FinanceMasterSort.paymentType.name,
          label: FinanceMasterKeys.paymentType,
        ),
    ],
    current: (query) => [
      for (final sort in query.sort.criteria)
        FilterBarSort(sort.field.name, sort.ascending),
    ],
    tableKey: (query) => query.sort.criteria.first.field.name,
    tableAscending: (query) => query.sort.criteria.first.ascending,
    apply: (cubit, sorts) {
      final values = sorts.isEmpty
          ? [
              FilterBarSort(FinanceMasterSort.name.name, true),
            ]
          : sorts;
      cubit.setQuery(cubit.state.query.copyWith(
        page: 1,
        sort: SortCriteria.of([
          for (final sort in values)
            SortCriterion(
              FinanceMasterSort.values.byName(sort.key),
              sort.ascending
                  ? SortDirection.ascending
                  : SortDirection.descending,
            ),
        ]),
      ));
    },
    applyTable: (cubit, sort) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: SortCriteria.single(
          FinanceMasterSort.values.byName(sort.key),
          direction: sort.ascending
              ? SortDirection.ascending
              : SortDirection.descending,
        ),
      ),
    ),
  ),
  filterControls: (_) => const [],
  activeFilters: (slot) {
    final query = slot.state.query;
    return [
      if (query.active != null)
        FilterBarFilter(
          id: 'active',
          label: FinanceMasterKeys.status,
          value: (query.active!
                  ? FinanceMasterKeys.active
                  : FinanceMasterKeys.inactive)
              .tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            query.copyWith(page: 1, clearActive: true),
          ),
        ),
      if (query.appliesTo != null)
        FilterBarFilter(
          id: 'appliesTo',
          label: FinanceMasterKeys.appliesTo,
          value: financeMasterValueKey(query.appliesTo)
              .tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            query.copyWith(page: 1, clearAppliesTo: true),
          ),
        ),
      if (query.paymentType != null || query.paymentTypeUnset)
        FilterBarFilter(
          id: 'paymentType',
          label: FinanceMasterKeys.paymentType,
          value: financeMasterValueKey(
            query.paymentTypeUnset ? null : query.paymentType,
          ).tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            query.copyWith(page: 1, clearPaymentType: true),
          ),
        ),
    ];
  },
  breadcrumb: (_) => const FinanceBreadcrumb(section: FinanceMasterKeys.title),
  capabilities: const CrudCapabilities(
    duplicate: false,
    bulkSelection: false,
    showRowActions: true,
  ),
  viewModes: const [AppViewMode.cards, AppViewMode.table],
  providersWrapper: (child) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => FinanceMasterStatsCubit(
          sl<FinanceMasterRepository>(),
        )..load(initialKind),
      ),
    ],
    child: child,
  ),
  onMutated: (context) => context.read<FinanceMasterStatsCubit>().refresh(),
  onQueryChanged: (context, query) {
    final stats = context.read<FinanceMasterStatsCubit>();
    if (stats.state.kind != query.kind) stats.load(query.kind);
  },
  headerExtras: (slot) => [
    if (!slot.cubit.canManage) const AppBadge(label: FinanceMasterKeys.readOnly),
  ],
  toolbarViewSelector: (slot) => AppTabs(
    selectedIndex: slot.state.query.kind == FinanceMasterKind.expenseCategory ? 0 : 1,
    tabs: const [
      AppTab.selector(label: FinanceMasterKeys.expenseCategories),
      AppTab.selector(label: FinanceMasterKeys.paymentReasons),
    ],
    onChanged: (index) => slot.cubit.setKind(
      index == 0 ? FinanceMasterKind.expenseCategory : FinanceMasterKind.paymentReason,
    ),
  ),
  statsBuilder: (slot) => BlocBuilder<
    FinanceMasterStatsCubit,
    FinanceMasterStatsState
  >(
    builder: (context, stats) => FinanceMasterStatsBar(
      kind: slot.state.query.kind,
      query: slot.state.query,
      state: stats,
      onSelected: (key) => slot.cubit.setQuery(
        financeMasterQueryForStat(slot.state.query, key),
      ),
    ),
  ),
  flows: CrudFlowsConfig<FinanceMasterRow, FinanceMasterCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        await editFinanceMaster(context, context.read<FinanceMasterCubit>(), item) != null,
    onSaved: (cubit, {required isNew}) async { }, // save already reloads
    itemLabel: (row) => row.name,
    labels: financeMasterCrudLabels,
    isActive: (row) => row.active,
    confirmActivation: true,
    activate: (cubit, row) => cubit.setActive(row, true),
    deactivate: (cubit, row) => cubit.setActive(row, false),
  ),
  dataSection: financeMasterDataSection,
);
