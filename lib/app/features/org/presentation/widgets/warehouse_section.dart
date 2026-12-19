import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/org_editor_helpers.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/warehouse_editor.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/widgets/org_query_controls.dart';

class WarehouseSection extends StatefulWidget {
  const WarehouseSection({
    super.key,
    required this.cubit,
    required this.state,
    this.branch,
  });

  final OrgCubit cubit;
  final OrgState state;
  final Branch? branch;

  @override
  State<WarehouseSection> createState() => _WarehouseSectionState();
}

class _WarehouseSectionState extends State<WarehouseSection> {
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    final cubit = widget.cubit;
    final state = widget.state;
    return Padding(
      padding: context.ui.padding.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppText(OrgKeys.warehouses, type: AppTextType.titleMedium),
          if (cubit.canManage())
            AppButton(
              OrgKeys.addWarehouse,
              icon: AppIcons.add,
              onPressed: state.saving || _confirming
                  ? null : () => _edit(context),
            ),
          OrgQueryControls(
            query: state.warehouses.query,
            onSearch: cubit.searchWarehouses,
            onQuery: cubit.loadWarehouses,
          ),
          context.ui.spacing.gap(AppSpacing.sm),
          OrgResults<Warehouse>(
            state: state.warehouses,
            empty: OrgKeys.emptyWarehouses,
            onQuery: cubit.loadWarehouses,
            row: (warehouse) => _card(context, warehouse),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Warehouse warehouse) => AppCard(
    padding: AppSpacing.sm,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppText.raw(warehouse.name),
            AppText.raw(warehouse.code),
            AppBadge(
              label: warehouseTypeLabel(warehouse.type),
              tone: switch (warehouse.type) {
                WarehouseType.general => AppBadgeTone.neutral,
                WarehouseType.shopFloor => AppBadgeTone.success,
                WarehouseType.central => AppBadgeTone.info,
                WarehouseType.returns => AppBadgeTone.warning,
                WarehouseType.damaged => AppBadgeTone.error,
              },
            ),
            AppBadge(
              label: warehouse.isActive ? OrgKeys.active : OrgKeys.inactive,
              tone: warehouse.isActive
                  ? AppBadgeTone.success : AppBadgeTone.neutral,
            ),
            if (widget.cubit.canManage())
              AppRowActions(
                primary: [
                  AppRowAction(
                    icon: AppIcons.edit,
                    labelKey: OrgKeys.edit,
                    onPressed: widget.state.saving || _confirming
                        ? null : () => _edit(context, warehouse: warehouse),
                  ),
                  AppRowAction(
                    icon: warehouse.isActive
                        ? AppIcons.visibilityOff : AppIcons.visibility,
                    labelKey: warehouse.isActive
                        ? OrgKeys.deactivate : OrgKeys.activate,
                    onPressed: widget.state.saving || _confirming
                        ? null : () => _toggle(context, warehouse),
                  ),
                ],
              ),
          ],
        ),
        AppText(warehouse.isSellable
            ? OrgKeys.sellable : OrgKeys.notSellable),
        if (warehouse.isOnlineFulfillment) const AppText(OrgKeys.online),
        if (warehouse.address?.isNotEmpty == true)
          AppText.raw(warehouse.address!),
      ],
    ),
  );

  Future<void> _edit(BuildContext context, {Warehouse? warehouse}) async {
    widget.cubit.clearWriteFailure();
    await showAppFormDialog<Warehouse>(
      context,
      (_) => WarehouseEditor(
        cubit: widget.cubit,
        branch: widget.branch,
        warehouse: warehouse,
      ),
    );
  }

  Future<void> _toggle(BuildContext context, Warehouse warehouse) async {
    if (_confirming) return;
    setState(() => _confirming = true);
    final cubit = widget.cubit;
    final risk = await cubit.risksDamagedReceipt(warehouse);
    if (!context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: warehouse.isActive ? OrgKeys.deactivate : OrgKeys.activate,
      messageKey: risk ? OrgKeys.lastDamaged : OrgKeys.confirmChange,
      severity: ConfirmDialogSeverity.warning,
    );
    if (!context.mounted) return;
    if (confirmed) {
      await cubit.setWarehouseActive(warehouse, !warehouse.isActive);
    }
    if (mounted) setState(() => _confirming = false);
  }
}
