import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:flutter/material.dart';

import '../domain/org_pos_failure_keys.dart';
import '../domain/org_pos_models.dart';
import 'localization/org_pos_keys.dart';
import 'org_pos_list_cubit.dart';
import 'dialogs/org_pos_terminal_editor.dart';

typedef OrgPosData = CrudDataContext<OrgPosRow, OrgPosQuery, OrgPosListCubit>;

Widget _display(String? value) =>
    value == null ? const AppText(OrgPosKeys.missing) : AppText.raw(value);

Widget _terminalStatus(OrgPosTerminal row) => AppBadge(
  label: row.active ? OrgPosKeys.active : OrgPosKeys.inactive,
  tone: row.active ? AppBadgeTone.success : AppBadgeTone.neutral,
);

AppKey _cashierStatus(OrgPosCashier row) {
  if (row.userId == null) return OrgPosKeys.noAccount;
  if (!row.accountActive) return OrgPosKeys.inactiveAccount;
  if (row.isDefault) return OrgPosKeys.defaultTerminal;
  return row.assigned ? OrgPosKeys.assigned : OrgPosKeys.unassigned;
}

List<DataTableColumn<OrgPosRow>> orgPosColumns(OrgPosTab tab) =>
    tab == OrgPosTab.terminals
    ? [
        DataTableColumn(
          labelKey: OrgPosKeys.nameLabel,
          sortKey: OrgPosSort.name.name,
          priority: DataTableColumnPriority.primary,
          cellBuilder: (_, row) => AppText.raw(row.label),
        ),
        DataTableColumn(
          labelKey: OrgPosKeys.code,
          sortKey: OrgPosSort.code.name,
          cellBuilder: (_, row) => AppText.raw((row as OrgPosTerminal).code),
        ),
        DataTableColumn(
          labelKey: OrgPosKeys.cashbox,
          cellBuilder: (_, row) =>
              _display((row as OrgPosTerminal).cashbox?.name),
        ),
        DataTableColumn(
          labelKey: OrgPosKeys.bank,
          cellBuilder: (_, row) => _display((row as OrgPosTerminal).bank?.name),
        ),
        DataTableColumn(
          labelKey: OrgPosKeys.warehouse,
          cellBuilder: (_, row) =>
              _display((row as OrgPosTerminal).warehouse?.name),
        ),
        DataTableColumn(
          labelKey: OrgPosKeys.status,
          cellBuilder: (_, row) => _terminalStatus(row as OrgPosTerminal),
        ),
      ]
    : [
        DataTableColumn(
          labelKey: OrgPosKeys.employee,
          sortKey: OrgPosSort.employeeName.name,
          priority: DataTableColumnPriority.primary,
          cellBuilder: (_, row) =>
              AppText.raw((row as OrgPosCashier).employeeName),
        ),
        DataTableColumn(
          labelKey: OrgPosKeys.username,
          sortKey: OrgPosSort.username.name,
          cellBuilder: (_, row) => _display((row as OrgPosCashier).username),
        ),
        DataTableColumn(
          labelKey: OrgPosKeys.status,
          cellBuilder: (_, row) =>
              AppText(_cashierStatus(row as OrgPosCashier)),
        ),
      ];

Widget orgPosCard(BuildContext context, OrgPosRow row) => Column(
  spacing: context.ui.spacing.xs,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: switch (row) {
    OrgPosTerminal terminal => [
      AppText.raw(terminal.name, type: AppTextType.titleMedium),
      AppText.raw(terminal.code),
      _terminalStatus(terminal),
      _CardField(OrgPosKeys.cashbox, terminal.cashbox?.name),
      _CardField(OrgPosKeys.warehouse, terminal.warehouse?.name),
      _CardField(OrgPosKeys.bank, terminal.bank?.name),
    ],
    OrgPosCashier cashier => [
      AppText.raw(cashier.employeeName, type: AppTextType.titleMedium),
      if (cashier.username case final username?) AppText.raw(username),
      AppText(_cashierStatus(cashier)),
    ],
  },
);

class _CardField extends StatelessWidget {
  const _CardField(this.label, this.value);
  final AppKey label;
  final String? value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, type: AppTextType.labelSmall),
      _display(value),
    ],
  );
}

List<AppRowAction> orgPosActions(
  BuildContext context,
  OrgPosData data,
  OrgPosRow row,
) {
  final cubit = data.cubit;
  if (!cubit.canManage) return const [];
  final busy = data.busyIds.contains(row.id);
  if (row is OrgPosTerminal) {
    return [
      AppRowAction(
        icon: AppIcons.edit,
        labelKey: OrgPosKeys.edit,
        onPressed: busy
            ? null
            : () async {
                final saved = await editOrgPosTerminal(context, cubit, row);
                if (saved != null && !cubit.isClosed) await cubit.saved();
              },
      ),
      AppRowAction(
        icon: row.active ? AppIcons.block : AppIcons.check,
        labelKey: row.active ? OrgPosKeys.deactivate : OrgPosKeys.activate,
        disabledReasonKey: row.active && row.hasOpenShift
            ? OrgPosFailureKey.openShift
            : null,
        onPressed: busy || (row.active && row.hasOpenShift)
            ? null
            : () => showConfirmDialog(
                context,
                titleKey: row.active
                    ? OrgPosKeys.deactivate
                    : OrgPosKeys.activate,
                messageKey: OrgPosKeys.confirmStatus,
                severity: ConfirmDialogSeverity.warning,
                onConfirm: () async => (await cubit.setStatus(
                  row,
                )).fold((failure) => failure.messageKey, (_) => null),
              ),
      ),
    ];
  }
  final cashier = row as OrgPosCashier;
  final terminal = data.query.terminal;
  if (terminal == null) return const [];
  final actor = cubit.access.state.snapshot;
  final isSelf =
      actor != null && cashier.userId == actor.userId && !actor.isSuperAdmin;
  AppRowAction action(
    OrgPosAssignment operation,
    AppKey label,
    AppIconData icon,
    AppKey? reason,
  ) => AppRowAction(
    icon: icon,
    labelKey: label,
    disabledReasonKey: reason,
    destructive: operation == OrgPosAssignment.remove,
    onPressed: busy || reason != null
        ? null
        : () => showConfirmDialog(
            context,
            titleKey: label,
            messageKey: OrgPosKeys.confirmAssignment,
            severity: operation == OrgPosAssignment.remove
                ? ConfirmDialogSeverity.warning
                : ConfirmDialogSeverity.normal,
            onConfirm: () async => (await cubit.assign(
              terminal,
              cashier,
              operation,
            )).fold((failure) => failure.messageKey, (_) => null),
          ),
  );
  final AppKey? createReason = cashier.userId == null
      ? OrgPosKeys.noAccount
      : !cashier.accountActive
      ? OrgPosKeys.inactiveAccount
      : isSelf
      ? OrgPosFailureKey.selfAssignment
      : !cashier.canAssign
      ? OrgPosFailureKey.ineligible
      : null;
  if (!cashier.assigned) {
    return [
      action(
        OrgPosAssignment.assign,
        OrgPosKeys.assign,
        AppIcons.add,
        createReason,
      ),
    ];
  }
  return [
    if (!cashier.isDefault)
      action(
        OrgPosAssignment.makeDefault,
        OrgPosKeys.makeDefault,
        AppIcons.starOutline,
        !cashier.canManageAssignment
            ? OrgPosFailureKey.selfAssignment
            : createReason,
      ),
    action(
      OrgPosAssignment.remove,
      OrgPosKeys.remove,
      AppIcons.close,
      !cashier.canManageAssignment
          ? OrgPosFailureKey.selfAssignment
          : cashier.hasOpenShift
          ? OrgPosFailureKey.openShift
          : null,
    ),
  ];
}
