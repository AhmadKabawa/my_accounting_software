import 'package:accounting_software/app/features/pricing/price_lists/presentation/routing/assignment_actions.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/org_pos_models.dart';
import '../../domain/org_pos_repository.dart';
import '../localization/org_pos_keys.dart';
import '../org_pos_list_config.dart';
import '../org_pos_list_cubit.dart';
import 'org_pos_wizard_page.dart';

class OrgPosTerminalsPage extends StatelessWidget {
  const OrgPosTerminalsPage({
    super.key,
    required this.access,
    this.tab = OrgPosTab.terminals,
    this.create = false,
    this.repository,
    this.messages,
  });

  final AccessCubit access;
  final OrgPosTab tab;
  final bool create;
  final OrgPosRepository? repository;
  final FlashMessages? messages;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      if (state.status == AccessStatus.loading ||
          state.status == AccessStatus.initial) {
        return const DetailPageTemplate(
          titleKey: OrgPosKeys.title,
          state: AppPageState.loading,
          sections: [],
        );
      }
      final branch = state.selectedBranchId;
      if (state.isReady &&
          !create &&
          tab == OrgPosTab.terminals &&
          branch != null &&
          access.canOperate(Permissions.users.manage) &&
          !access.can(Permissions.pos.manage)) {
        return FormPageTemplate(
          titleKey: OrgPosKeys.title,
          child: AssignmentButton(access: access),
        );
      }
      if (!state.isReady ||
          !access.can(Permissions.pos.manage) ||
          branch == null ||
          !canConfigurePos(access, branch)) {
        return DetailPageTemplate(
          titleKey: OrgPosKeys.title,
          state: AppPageState.empty,
          sections: const [],
          emptyState: AppEmptyState(
            icon: AppIcons.info,
            titleKey:
                state.failure?.messageKey ??
                (state.isReady && access.can(Permissions.pos.manage)
                    ? OrgPosKeys.chooseBranch
                    : ErrorKeys.permission),
            descriptionKey: OrgPosKeys.description,
            action: state.status == AccessStatus.failure
                ? AppButton(OrgPosKeys.retry, onPressed: access.retry)
                : null,
          ),
        );
      }
      final repo = repository ?? sl<OrgPosRepository>();
      if (create) {
        return OrgPosWizardPage(
          key: ValueKey(branch),
          repository: repo,
          access: access,
          branch: branch,
        );
      }
      final branchName = state.snapshot!.branches
          .firstWhere((item) => item.id == branch)
          .name;
      return BlocProvider.value(
        value: access,
        child: CrudListScreen(
          key: ValueKey((branch, tab)),
          config: orgPosListConfig(
            tab,
            branchName,
            () => OrgPosListCubit(
              repo,
              access,
              branch,
              tab,
              messages ?? sl<FlashMessages>(),
            ),
          ),
        ),
      );
    },
  );
}
