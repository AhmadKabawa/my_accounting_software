import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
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
import 'package:accounting_software/app/features/finance/banks/presentation/dialogs/bank_editor.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';

CrudListConfig<Bank, BankQuery, BanksListCubit, PagedMutationKind>
banksListConfig(
  BanksListCubit Function() create,
  ValueChanged<Bank> openAccounts,
) => CrudListConfig(
  screenId: 'finance.banks',
  titleKey: BankKeys.banks,
  manageAccess: Permission.anyOf([
    Permissions.finance.manage, Permissions.masterData.manage,
  ]),
  searchHintKey: BankKeys.searchBanks,
  addLabelKey: BankKeys.newBank,
  createCubit: create,
  onAdd: (context) => _edit(context, context.read<BanksListCubit>()),
  rowId: (row) => row.id,
  itemLabel: (row) => row.draft.name,
  sort: bankSort<Bank, BanksListCubit>(BankKeys.name, BankKeys.code),
  filterControls: bankFilters<Bank, BanksListCubit>,
  activeFilters: bankActiveFilters<Bank, BanksListCubit>,
  breadcrumb: (context) => AppButton(
    CommonKeys.goHome,
    variant: AppButtonVariant.outlined,
    icon: AppIcons.back,
    onPressed: () => context.goNamed(HomeRoutes.home.name),
  ),
  capabilities: const CrudCapabilities(
    duplicate: false, bulkSelection: false, showRowActions: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onPageSizeChanged: (cubit, size) => cubit.setQuery(
    cubit.state.query.copyWith(page: 1, pageSize: size),
  ),
  headerExtras: (slot) => [
    if (!slot.canManage) const AppBadge(label: BankKeys.readOnly),
  ],
  dataSection: (data) => CrudDataSection<Bank, BankQuery, BanksListCubit>(
    data: data,
    labels: const CrudLabels(edit: BankKeys.edit),
    icon: AppIcons.cash,
    emptyTitleKey: BankKeys.noBanks,
    emptyDescriptionKey: BankKeys.emptyDescription,
    noResultsTitleKey: BankKeys.noResults,
    noResultsDescriptionKey: BankKeys.emptyDescription,
    columns: [
      DataTableColumn<Bank>(
        labelKey: BankKeys.name, sortKey: BankSort.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.draft.name),
      ),
      DataTableColumn<Bank>(
        labelKey: BankKeys.code, sortKey: BankSort.code.name,
        cellBuilder: (_, row) => bankText(row.draft.code),
      ),
      DataTableColumn<Bank>(
        labelKey: BankKeys.status,
        cellBuilder: (_, row) => bankStatus(row.active),
      ),
    ],
    cardBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(row.draft.name, type: AppTextType.titleMedium),
        bankText(row.draft.code),
        bankStatus(row.active),
      ],
    ),
    onRowTap: data.cubit.access.readAccounts ? openAccounts : null,
    extraRowActions: (context, row) => [
      if (data.cubit.access.readAccounts)
        AppRowAction(icon: AppIcons.info, labelKey: BankKeys.accounts,
          onPressed: () => openAccounts(row)),
      if (data.cubit.access.manageBanks) ...[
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

Future<void> _edit(
  BuildContext context, BanksListCubit cubit, [Bank? original]
) async {
  if (!cubit.access.manageBanks) return;
  await showAppFormDialog<Bank>(
    context, (_) => BankEditor(cubit: cubit, original: original),
  );
}

Future<void> _toggle(
  BuildContext context, BanksListCubit cubit, Bank row,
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

