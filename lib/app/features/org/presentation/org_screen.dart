import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/branch_editor.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/warehouse_editor.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:accounting_software/app/features/org/presentation/widgets/org_query_controls.dart';
import 'package:accounting_software/app/features/org/presentation/widgets/warehouse_section.dart';
class OrgScreen extends StatelessWidget {
  const OrgScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrgCubit>();
    final detail = cubit.fixedBranchId != null;
    return Scaffold(
      body: SafeArea(
        child: FormPageTemplate(
          titleKey: OrgKeys.title,
          child: BlocBuilder<OrgCubit, OrgState>(
            builder: (context, state) {
              final canManage = cubit.canManage();
              return Padding(
                padding: context.ui.padding.vertical(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: context.ui.spacing.sm,
                      children: [
                        AppButton(
                          detail ? OrgKeys.back : OrgKeys.home,
                          icon: AppIcons.back,
                          variant: AppButtonVariant.outlined,
                          onPressed: () => context.goNamed(
                            detail ? OrgRoutes.management.name
                                : HomeRoutes.home.name,
                          ),
                        ),
                        if (canManage && !detail)
                          AppButton(
                            OrgKeys.addBranch,
                            icon: AppIcons.add,
                            onPressed: state.saving
                                ? null : () => _editBranch(context),
                          ),
                        if (!canManage)
                          const AppBadge(label: OrgKeys.readOnly),
                      ],
                    ),
                    if (state.writeFailure != null)
                      InlineBanner(
                        messageKey: state.writeFailure!.messageKey,
                        variant: InlineBannerVariant.error,
                        onDismiss: cubit.clearWriteFailure,
                      ),
                    if (!detail)
                      OrgQueryControls(
                        query: state.branches.query,
                        onSearch: cubit.searchBranches,
                        onQuery: cubit.loadBranches,
                      ),
                    context.ui.spacing.gap(AppSpacing.md),
                    OrgResults<Branch>(
                      state: state.branches,
                      empty: OrgKeys.emptyBranches,
                      onQuery: cubit.loadBranches,
                      row: (branch) => _branchCard(
                        context, cubit, state, branch, canManage,
                      ),
                    ),
                    if (!detail && cubit.canCentral())
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppButton(
                              OrgKeys.centralWarehouse,
                              icon: state.expanded &&
                                      state.warehouseBranchId == null
                                  ? AppIcons.collapse : AppIcons.expand,
                              variant: AppButtonVariant.outlined,
                              onPressed: () {
                                if (state.expanded &&
                                    state.warehouseBranchId == null) {
                                  cubit.collapse();
                                } else {
                                  cubit.expand(null);
                                }
                              },
                            ),
                            if (state.expanded &&
                                state.warehouseBranchId == null)
                              WarehouseSection(
                                key: const ValueKey('central'),
                                state: state,
                                cubit: cubit,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
  Widget _branchCard(
    BuildContext context,
    OrgCubit cubit,
    OrgState state,
    Branch branch,
    bool manage,
  ) {
    final expanded =
        state.expanded && state.warehouseBranchId == branch.id;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppText.raw(branch.name, type: AppTextType.titleMedium),
              AppText.raw(branch.code),
              AppBadge(
                label: branch.isActive ? OrgKeys.active : OrgKeys.inactive,
                tone: branch.isActive
                    ? AppBadgeTone.success : AppBadgeTone.neutral,
              ),
              AppRowActions(
                primary: [
                  if (manage)
                    AppRowAction(
                      icon: AppIcons.edit,
                      labelKey: OrgKeys.edit,
                      onPressed: state.saving
                          ? null : () => _editBranch(context, branch: branch),
                    ),
                  if (manage)
                    AppRowAction(
                      icon: branch.isActive
                          ? AppIcons.visibilityOff : AppIcons.visibility,
                      labelKey: branch.isActive
                          ? OrgKeys.deactivate : OrgKeys.activate,
                      onPressed: state.saving
                          ? null : () => _toggleBranch(context, branch),
                    ),
                  if (cubit.fixedBranchId == null)
                    AppRowAction(
                      icon: AppIcons.info,
                      labelKey: OrgKeys.details,
                      onPressed: () => context.pushNamed(
                        OrgRoutes.details.name,
                        pathParameters: {'id': branch.id.toString()},
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (branch.address?.isNotEmpty == true)
            AppText.raw(branch.address!),
          if (branch.phone?.isNotEmpty == true) AppText.raw(branch.phone!),
          context.ui.spacing.gap(AppSpacing.sm),
          AppButton(
            expanded ? OrgKeys.hideWarehouses : OrgKeys.showWarehouses,
            icon: expanded ? AppIcons.collapse : AppIcons.expand,
            variant: AppButtonVariant.outlined,
            onPressed: () {
              if (expanded) {
                cubit.collapse();
              } else {
                cubit.expand(branch.id);
              }
            },
          ),
          if (expanded)
            WarehouseSection(
              key: ValueKey(branch.id),
              cubit: cubit,
              branch: branch,
              state: state,
            ),
        ],
      ),
    );
  }
  Future<void> _editBranch(BuildContext context, {Branch? branch}) async {
    final cubit = context.read<OrgCubit>();
    cubit.clearWriteFailure();
    final saved = await showAppFormDialog<Branch>(
      context,
      (_) => BranchEditor(cubit: cubit, branch: branch),
    );
    if (saved == null || branch != null || !context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: OrgKeys.createDamagedTitle,
      messageKey: OrgKeys.createDamagedMessage,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: OrgKeys.addWarehouse,
    );
    if (!confirmed || !context.mounted) return;
    cubit.clearWriteFailure();
    await showAppFormDialog<Warehouse>(
      context,
      (_) => WarehouseEditor(
        cubit: cubit,
        branch: saved,
        initialType: WarehouseType.damaged,
      ),
    );
    if (!context.mounted) return;
    context.pushNamed(
      OrgRoutes.details.name,
      pathParameters: {'id': saved.id.toString()},
    );
  }
  Future<void> _toggleBranch(BuildContext context, Branch branch) async {
    final cubit = context.read<OrgCubit>();
    final confirmed = await showConfirmDialog(
      context,
      titleKey: branch.isActive ? OrgKeys.deactivate : OrgKeys.activate,
      messageKey: OrgKeys.confirmChange,
      severity: ConfirmDialogSeverity.warning,
    );
    if (!confirmed || !context.mounted) return;
    await cubit.setBranchActive(branch, !branch.isActive);
  }
}
