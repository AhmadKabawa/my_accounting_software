import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_controls.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/dialogs/bank_account_editor.dart';

CrudListConfig<BankAccount, BankQuery, BankAccountsCubit, PagedMutationKind>
bankAccountsListConfig(
  Bank bank,
  BankAccountsCubit Function() create,
  VoidCallback back,
) => CrudListConfig(
  screenId: 'finance.bank_accounts',
  titleKey: BankKeys.accounts,
  manageAccess: Permissions.finance.manage,
  searchHintKey: BankKeys.searchAccounts,
  addLabelKey: BankKeys.newAccount,
  createCubit: create,
  onAdd: (context) => _edit(context, context.read<BankAccountsCubit>()),
  rowId: (row) => row.id,
  itemLabel: (row) => row.draft.name,
  sort: bankSort<BankAccount, BankAccountsCubit>(
    BankKeys.accountName, BankKeys.number,
  ),
  filterControls: bankFilters<BankAccount, BankAccountsCubit>,
  activeFilters: bankActiveFilters<BankAccount, BankAccountsCubit>,
  breadcrumb: (_) => AppButton(
    BankKeys.banks, icon: AppIcons.back,
    variant: AppButtonVariant.outlined, onPressed: back,
  ),
  capabilities: CrudCapabilities(
    showAddAction: bank.active,
    duplicate: false, bulkSelection: false, showRowActions: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onPageSizeChanged: (cubit, size) => cubit.setQuery(
    cubit.state.query.copyWith(page: 1, pageSize: size),
  ),
  headerExtras: (slot) => [
    AppText.raw(bank.draft.name, type: AppTextType.titleMedium),
    if (!slot.canManage) const AppBadge(label: BankKeys.readOnly),
    if (!bank.active) const AppText(BankKeys.bankInactive),
  ],
  dataSection: (data) =>
      CrudDataSection<BankAccount, BankQuery, BankAccountsCubit>(
    data: data,
    labels: const CrudLabels(edit: BankKeys.edit),
    icon: AppIcons.cash,
    emptyTitleKey: BankKeys.noAccounts,
    emptyDescriptionKey: BankKeys.emptyDescription,
    noResultsTitleKey: BankKeys.noResults,
    noResultsDescriptionKey: BankKeys.emptyDescription,
    columns: [
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.accountName, sortKey: BankSort.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.draft.name),
      ),
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.number, sortKey: BankSort.code.name,
        cellBuilder: (_, row) => bankText(row.draft.number),
      ),
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.branch, cellBuilder: (_, row) => _branch(row),
      ),
      DataTableColumn<BankAccount>(
        labelKey: BankKeys.currency,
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
    extraRowActions: (context, row) => [
      if (data.cubit.access.canWriteAccount(row.draft.branchId)) ...[
        AppRowAction(icon: AppIcons.edit, labelKey: BankKeys.edit,
          onPressed: data.busyIds.contains(row.id)
              ? null : () => _edit(context, data.cubit, row)),
        AppRowAction(
          icon: row.active ? AppIcons.close : AppIcons.check,
          labelKey: row.active ? BankKeys.deactivate : BankKeys.activate,
          onPressed: data.busyIds.contains(row.id)
              ? null : () => _toggle(context, data.cubit, row),
        ),
      ],
    ],
  ),
);

Widget _branch(BankAccount row) => row.draft.branchId == null
    ? const AppText(BankKeys.global) : bankText(row.branch?.name);

Future<void> _edit(
  BuildContext context, BankAccountsCubit cubit, [BankAccount? original]
) async {
  if (!cubit.access.canWriteAccount(original?.draft.branchId) ||
      original == null && !cubit.bank.active) return;
  await showAppFormDialog<BankAccount>(
    context, (_) => BankAccountEditor(cubit: cubit, original: original),
  );
}

Future<void> _toggle(
  BuildContext context, BankAccountsCubit cubit, BankAccount row,
) async {
  await showConfirmDialog(
    context,
    titleKey: row.active ? BankKeys.deactivate : BankKeys.activate,
    messageKey: BankKeys.confirmStatus,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(row)).fold(
      (failure) => failure.messageKey, (_) => null,
    ),
  );
}

