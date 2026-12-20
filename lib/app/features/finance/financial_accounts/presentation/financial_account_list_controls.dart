import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';

FinancialAccountKeys accountTypeKey(FinancialAccountType type) =>
    type == FinancialAccountType.cash
        ? FinancialAccountKeys.cash : FinancialAccountKeys.bank;

CrudSortConfig<FinancialAccountQuery, FinancialAccountsCubit>
financialAccountSort() => CrudSortConfig(
  options: [
    FilterBarSortOption(
      key: FinancialAccountSort.name.name, label: FinancialAccountKeys.name,
    ),
    FilterBarSortOption(
      key: FinancialAccountSort.type.name, label: FinancialAccountKeys.type,
    ),
  ],
  current: (query) => [
    for (final sort in query.sort.criteria)
      FilterBarSort(sort.field.name, sort.ascending),
  ],
  tableKey: (query) => query.sort.criteria.first.field.name,
  tableAscending: (query) => query.sort.criteria.first.ascending,
  apply: (cubit, sorts) {
    if (sorts.isEmpty) return;
    cubit.setQuery(cubit.state.query.copyWith(
      page: 1,
      sort: SortCriteria.of([
        for (final sort in sorts)
          SortCriterion(
            FinancialAccountSort.values.byName(sort.key),
            sort.ascending ? SortDirection.ascending : SortDirection.descending,
          ),
      ]),
    ));
  },
  applyTable: (cubit, sort) => cubit.setQuery(cubit.state.query.copyWith(
    page: 1,
    sort: SortCriteria.single(
      FinancialAccountSort.values.byName(sort.key),
      direction: sort.ascending
          ? SortDirection.ascending : SortDirection.descending,
    ),
  )),
);

typedef AccountListSlot = CrudSlotContext<
  FinancialAccountRow, FinancialAccountQuery, FinancialAccountsCubit
>;

List<FilterBarFilter> financialAccountActiveFilters(AccountListSlot slot) => [
  if (slot.state.query.active != null)
    FilterBarFilter(
      id: 'active',
      label: FinancialAccountKeys.status,
      value: (slot.state.query.active! ? FinancialAccountKeys.active
          : FinancialAccountKeys.inactive).tr(context: slot.context),
      onRemove: () => slot.cubit.setQuery(
        slot.state.query.copyWith(page: 1, clearActive: true),
      ),
    ),
  if (slot.state.query.type != null)
    FilterBarFilter(
      id: 'type',
      label: FinancialAccountKeys.type,
      value: accountTypeKey(slot.state.query.type!).tr(context: slot.context),
      onRemove: () => slot.cubit.setQuery(
        slot.state.query.copyWith(page: 1, clearType: true),
      ),
    ),
];

