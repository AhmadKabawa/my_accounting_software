import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_controls.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_bar.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/dialogs/bank_account_editor.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_picker_field.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';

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
    CurrencyPickerField(
      labelKey: BankKeys.currency,
      value: slot.state.query.currencyId,
      activeOnly: false,
      onChanged: (currencyId) => slot.cubit.setQuery(
        slot.state.query.copyWith(
          page: 1,
          currencyId: currencyId,
          clearCurrency: currencyId == null,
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
        value: contextCurrencyLabel(slot.context, slot.state.query.currencyId!),
        onRemove: () => slot.cubit.setQuery(
          slot.state.query.copyWith(page: 1, clearCurrency: true),
        ),
      ),
  ],
  breadcrumb: (context) => AppBreadcrumb(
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
        create: (_) => CurrencyOptionsCubit(
          sl<GetCurrenciesUseCase>(),
        )..load(),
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
        onPressed: () => _editBankAccount(slot.context, slot.cubit),
      ),
  ],
  headerExtras: (slot) => [
    if (!slot.canManage) const AppBadge(label: BankKeys.readOnly),
    if (!bank.active) const AppText(BankKeys.bankInactive),
  ],
  dataSection: bankAccountsDataSection,
);
