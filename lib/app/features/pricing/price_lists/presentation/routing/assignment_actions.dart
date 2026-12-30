import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import '../../domain/assignments.dart';
import '../assignment_form.dart';
import '../assignment_keys.dart';

class AssignmentButton extends StatelessWidget {
  const AssignmentButton({super.key, required this.access, this.user});
  final AccessCubit access;
  final String? user;
  @override
  Widget build(BuildContext context) =>
      action(context, access: access, user: user) ?? const SizedBox.shrink();

  static AppButton? action(
    BuildContext context, {
    required AccessCubit access,
    String? user,
  }) {
    final actor = access.state.snapshot?.userId;
    final branch = access.state.selectedBranchId;
    bool can() =>
        access.state.isReady &&
        actor != null &&
        access.state.snapshot?.userId == actor &&
        (user != null
            ? user != actor && access.can(Permissions.users.manage)
            : branch != null &&
                  access.state.selectedBranchId == branch &&
                  (access.canOperate(Permissions.pos.manage) ||
                      access.canOperate(Permissions.users.manage)));
    if (!can()) return null;
    return AppButton(
      AssignmentKeys.title,
      onPressed: () {
        if (!can()) return;
        showAppFormDialog<bool>(
          context,
          (_) => BlocBuilder<AccessCubit, AccessState>(
            bloc: access,
            builder: (_, _) => can()
                ? AssignmentForm(
                    repository: sl<AssignmentRepository>(),
                    user: user,
                    terminalBranch: user == null ? branch : null,
                    allowed: can,
                  )
                : EntityEditor(
                    config: EntityEditorConfig(
                      titleKey: AssignmentKeys.title,
                      state: AppPageState.error,
                      loadError: ErrorKeys.permission,
                      isDirty: () => false,
                      onSave: () async => null,
                      builder: (_, _) => const SizedBox.shrink(),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
