import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_controls.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/dialogs/bank_account_editor.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

Widget bankAccountsDataSection(
  CrudDataContext<BankAccount, BankQuery, BankAccountsCubit> data,
) => CrudDataSection<
    BankAccount,
    BankQuery,
    BankAccountsCubit
  >(
    data: data,
    labels: bankCrudLabels,
    statusColumn: CrudStatusColumnConfig<BankAccount>(
      labelKey: BankKeys.status,
      isActive: (row) => row.active,
      badgeBuilder: (_, row) => bankStatus(row.active),
      canToggleStatus: (row) => data.cubit.access.canWriteAccount(row.draft.branchId),
    ),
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
      if (canWrite) return const [];
      return [
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: BankKeys.edit,
          onPressed: null,
          disabledReasonKey: BankKeys.permissionRequired,
        ),
        AppRowAction(
          icon: row.active ? AppIcons.close : AppIcons.check,
          labelKey: row.active ? BankKeys.deactivate : BankKeys.activate,
          onPressed: null,
          disabledReasonKey: BankKeys.permissionRequired,
        ),
      ];
    },
  );

String contextCurrencyLabel(BuildContext context, int id) {
  final currency = context.watch<CurrencyOptionsCubit>().state.byId(id);
  return currency?.code ?? BankKeys.unknown.tr(context: context);
}

Widget _branch(BankAccount row) => row.draft.branchId == null
    ? const AppText(BankKeys.global)
    : bankText(row.branch?.name);

Future<BankAccount?> editBankAccount(
  BuildContext context,
  BankAccountsCubit cubit, [
  BankAccount? original,
]) async {
  if (!cubit.access.canWriteAccount(original?.draft.branchId) ||
      original == null && !cubit.bank.active) {
    return null;
  }
  return showAppFormDialog<BankAccount>(
    context,
    (_) => BankAccountEditor(cubit: cubit, original: original),
  );
}
