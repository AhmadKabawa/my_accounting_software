import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/branch_detail_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/branch_editor.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_controls.dart';
import 'package:accounting_software/app/features/org/presentation/pages/branch_warehouses_page.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

class BranchDetailsPage extends StatelessWidget {
  const BranchDetailsPage({
    super.key,
    required this.id,
    this.warehouses = false,
    this.suggestDamaged = false,
  });

  final int id;
  final bool warehouses;
  final bool suggestDamaged;

  @override
  Widget build(BuildContext context) {
    final access = OrgAccess(context.watch<AccessCubit>());
    return BlocProvider(
      key: ValueKey(id),
      create: (_) => sl<BranchDetailCubit>(param1: id)..load(),
      child: BlocBuilder<BranchDetailCubit, BranchDetailState>(
        builder: (context, state) {
          final cubit = context.read<BranchDetailCubit>();
          return switch (state) {
            BranchDetailLoading() => const DetailPageTemplate(
              titleKey: OrgKeys.branchOverview,
              sections: [],
              state: AppPageState.loading,
            ),
            BranchDetailError(:final failure) => DetailPageTemplate(
              titleKey: OrgKeys.branchOverview,
              state: AppPageState.error,
              errorKey: failure.messageKey,
              onRetry: cubit.load,
              sections: const [],
            ),
            BranchDetailReady(:final branch) when warehouses =>
              BranchWarehousesPage(
                branch: branch,
                suggestDamaged: suggestDamaged,
              ),
            BranchDetailReady(:final branch) => DetailPageTemplate(
              titleKey: OrgKeys.branchOverview,
              summary: AppText.raw(
                branch.name,
                type: AppTextType.headlineSmall,
              ),
              actions: [
                AppButton(
                  OrgKeys.back,
                  icon: AppIcons.back,
                  variant: AppButtonVariant.text,
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.goNamed(OrgRoutes.management.name);
                    }
                  },
                ),
                AppButton(
                  OrgKeys.warehouses,
                  icon: AppIcons.warehouses,
                  onPressed: () => _showWarehouses(context, branch),
                ),
                if (access.canWrite(id))
                  AppButton(
                    OrgKeys.editBranch,
                    icon: AppIcons.edit,
                    variant: AppButtonVariant.outlined,
                    onPressed: () => showBranchEditor(
                      context,
                      original: branch,
                      save: (draft) => cubit.save(branch, draft),
                    ),
                  ),
              ],
              sections: [
                AppPageSection(
                  titleKey: OrgKeys.details,
                  children: [
                    Wrap(
                      spacing: context.ui.spacing.lg,
                      runSpacing: context.ui.spacing.md,
                      children: [
                        _field(context, OrgKeys.code, AppText.raw(branch.code)),
                        _field(
                          context,
                          OrgKeys.status,
                          orgStatus(branch.isActive),
                        ),
                        _field(
                          context,
                          OrgKeys.address,
                          orgText(branch.address),
                        ),
                        _field(context, OrgKeys.phone, orgText(branch.phone)),
                      ],
                    ),
                    if (!access.canWrite(id)) const AppText(OrgKeys.readOnly),
                  ],
                ),
                if (access.canWrite(id))
                  AppPageSection(
                    titleKey: OrgKeys.warehouses,
                    children: [
                      const AppText(OrgKeys.damagedHint),
                      AppButtonGroup(
                        buttons: [
                          AppButton(
                            OrgKeys.createDamagedTitle,
                            icon: AppIcons.warehouses,
                            variant: AppButtonVariant.outlined,
                            onPressed: () => _showWarehouses(
                              context,
                              branch,
                              suggestDamaged: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          };
        },
      ),
    );
  }

  Widget _field(BuildContext context, AppKey label, Widget value) =>
      ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: AppComponentSize.fieldMediumWidth.of(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: context.ui.spacing.xs,
          children: [
            AppText(label, type: AppTextType.labelMedium),
            value,
          ],
        ),
      );

  void _showWarehouses(
    BuildContext context,
    Branch branch, {
    bool suggestDamaged = false,
  }) {
    context.pushNamed(
      OrgRoutes.warehouses.name,
      pathParameters: {'id': branch.id.toString()},
      queryParameters: {if (suggestDamaged) 'setup': 'damaged'},
    );
  }
}
