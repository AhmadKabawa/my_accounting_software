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
        onPressed: () => _edit(slot.context, slot.cubit),
      ),
  ],
  headerExtras: (slot) => [
    if (!slot.canManage) const AppBadge(label: BankKeys.readOnly),
    if (!bank.active) const AppText(BankKeys.bankInactive),
  ],
  dataSection: (data) => CrudDataSection<
    BankAccount,
    BankQuery,
    BankAccountsCubit
  >(
    data: data,
    labels: const CrudLabels(edit: BankKeys.edit),
    icon: AppIcons.cash,
    emptyTitleKey: BankKeys.noAccounts,
    emptyDescriptionKey: BankKeys.emptyDescription,
    noResultsTitleKey: BankKeys.noResults,
    noResultsDescriptionKey: BankKeys.emptyDescription,
    columns: [
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.accountName,
        sortKey: BankSort.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.draft.name),
      ),
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.number,
        cellBuilder: (_, row) => bankText(row.draft.number),
      ),
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.branch,
        cellBuilder: (_, row) => _branch(row),
      ),
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.currency,
        sortKey: BankSort.currency.name,
        cellBuilder: (_, row) => bankText(row.currency?.code),
      ),
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.status,
        cellBuilder: (_, row) => bankStatus(row.active),
      ),
    ],
    cardBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(row.draft.name, type: AppTextType.titleMedium),
        bankText(row.draft.number),
        _branch(row),
        bankText(row.currency?.code),
        bankStatus(row.active),
      ],
    ),
    extraRowActions: (context, row) {
      final canWrite = data.cubit.access.canWriteAccount(row.draft.branchId);
      return [
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: BankKeys.edit,
          onPressed: canWrite
              ? () => _edit(context, data.cubit, row)
              : null,
          disabledReasonKey: canWrite
              ? null
              : BankKeys.permissionRequired,
        ),
        AppRowAction(
          icon: row.active ? AppIcons.close : AppIcons.check,
          labelKey: row.active ? BankKeys.deactivate : BankKeys.activate,
          onPressed: canWrite
              ? () => _toggle(context, data.cubit, row)
              : null,
          disabledReasonKey: canWrite
              ? null
              : BankKeys.permissionRequired,
        ),
      ];
    },
  ),
);

String contextCurrencyLabel(BuildContext context, int id) {
  final currency = context.read<CurrencyOptionsCubit>().state.byId(id);
  return currency?.code ?? id.toString();
}

Widget _branch(BankAccount row) => row.draft.branchId == null
    ? const AppText(BankKeys.global)
    : bankText(row.branch?.name);

Future<void> _edit(
  BuildContext context,
  BankAccountsCubit cubit, [
  BankAccount? original,
]) async {
  if (!cubit.access.canWriteAccount(original?.draft.branchId) ||
      original == null && !cubit.bank.active) {
    return;
  }
  await showAppFormDialog<BankAccount>(
    context,
    (_) => BankAccountEditor(cubit: cubit, original: original),
  );
}

Future<void> _toggle(
  BuildContext context,
  BankAccountsCubit cubit,
  BankAccount row,
) async {
  await showConfirmDialog(
    context,
    titleKey: row.active ? BankKeys.deactivate : BankKeys.activate,
    messageKey: BankKeys.confirmStatus,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(row)).fold(
      (failure) => failure.messageKey,
      (_) => null,
    ),
  );
}
