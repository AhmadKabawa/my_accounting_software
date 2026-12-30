import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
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
  Widget build(BuildContext context) {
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
    if (!can()) return const SizedBox.shrink();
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
                : AppFormDialog(
                    titleKey: AssignmentKeys.title,
                    onSave: () async {},
                    saveEnabled: false,
                    child: const AppText(ErrorKeys.permission),
                  ),
          ),
        );
      },
    );
  }
}
