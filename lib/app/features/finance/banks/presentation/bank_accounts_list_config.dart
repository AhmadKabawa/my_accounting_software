import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_controls.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_bar.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_accounts_list_helpers.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_picker_field.dart';

CrudListConfig<
  BankAccount,
  BankQuery,
  BankAccountsCubit,
  PagedMutationKind
> bankAccountsListConfig(
  Bank bank,
  BankAccountsCubit Function() create,
  VoidCallback back,
  BanksRepository repository,
) => CrudListConfig(
  screenId: 'finance.bank_accounts',
  titleKey: BankKeys.accounts,
  manageAccess: Permission.anyOf([
    Permissions.finance.view,
    Permissions.finance.manage,
    Permissions.finance.payments,
    Permissions.accounting.view,
    Permissions.pos.session,
    Permissions.pos.manage,
    Permissions.reconcile.cash,
    Permissions.sales.post,
  ]),
  searchHintKey: BankKeys.searchAccounts,
  addLabelKey: BankKeys.newAccount,
  createCubit: create,
  rowId: (row) => row.id,
  itemLabel: (row) => row.draft.name,
  sort: CrudSortConfig(
    options: [
      FilterBarSortOption(
        key: BankSort.name.name,
        label: BankKeys.accountName,
      ),
      FilterBarSortOption(
        key: BankSort.currency.name,
        label: BankKeys.currency,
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
              BankSort.values.byName(sort.key),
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
          BankSort.values.byName(sort.key),
          direction: sort.ascending
              ? SortDirection.ascending
              : SortDirection.descending,
        ),
      ),
    ),
  ),
  filterControls: (slot) => [
    // The filter sheet may be hosted in the root Navigator overlay, outside
    // this screen's provider subtree. Re-expose the existing cubit instance
    // on the control so it remains available in either presentation context.
    BlocProvider.value(
      value: slot.context.read<CurrencyOptionsCubit>(),
      child: CurrencyPickerField(
        labelKey: BankKeys.currency,
        value: slot.state.query.currencyId,
        activeOnly: false,
        fieldWidth: AppFieldWidth.medium,
        onChanged: (currencyId) => slot.cubit.setQuery(
          slot.state.query.copyWith(
            page: 1,
            currencyId: currencyId,
            clearCurrency: currencyId == null,
          ),
        ),
      ),
    ),
  ],
  activeFilters: (slot) => [
    ...bankActiveFilters<BankAccount, BankAccountsCubit>(slot),
    if (slot.state.query.currencyId != null)
      FilterBarFilter(
        id: 'currency',
        label: BankKeys.currency,
        value: contextCurrencyLabel(
          slot.context,
          slot.state.query.currencyId!,
        ),
        onRemove: () => slot.cubit.setQuery(
          slot.state.query.copyWith(page: 1, clearCurrency: true),
        ),
      ),
  ],
  breadcrumb: (_) => AppBreadcrumb(
    items: [
      const AppBreadcrumbItem(label: NavKeys.finance),
      AppBreadcrumbItem(label: BankKeys.banks, onTap: back),
      AppBreadcrumbItem.text(label: bank.draft.name),
    ],
  ),
  capabilities: const CrudCapabilities(
    showAddAction: false,
    duplicate: false,
    bulkSelection: false,
    showRowActions: true,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  providersWrapper: (child) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => BankStatsCubit(
          repository,
          bankId: bank.id,
        )..load(const BankQuery()),
      ),
      BlocProvider(
        create: (_) => sl<CurrencyOptionsCubit>()..load(),
      ),
    ],
    child: child,
  ),
  onQueryChanged: (context, query) =>
      context.read<BankStatsCubit>().load(query),
  onMutated: (context) => context.read<BankStatsCubit>().refresh(),
  statsBuilder: (slot) => BlocBuilder<BankStatsCubit, BankStatsState>(
    builder: (context, stats) => BankStatsBar(
      query: slot.state.query,
      state: stats,
      onSelected: (key) => slot.cubit.setQuery(
        slot.state.query.copyWith(
          page: 1,
          active: key == 'active'
              ? true
              : key == 'inactive'
              ? false
              : null,
          clearActive: key == 'all',
        ),
      ),
    ),
  ),
  extraToolbarActions: (slot) => [
    if (slot.cubit.access.canWriteAccount(null) && bank.active)
      AppButton(
        BankKeys.newAccount,
        icon: AppIcons.add,
        onPressed: () => editBankAccount(slot.context, slot.cubit),
      ),
  ],
  headerExtras: (slot) => [
    if (!slot.cubit.access.manageAccounts)
      const AppBadge(label: BankKeys.readOnly),
    if (!bank.active) const AppText(BankKeys.bankInactive),
  ],
  dataSection: bankAccountsDataSection,
);
