import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../data/adjustment_repository.dart';
import '../domain/adjustment_access.dart';
import 'adjustment_keys.dart';

Future<bool?> reverseAdjustmentDialog(BuildContext context, AccessCubit access,
  AdjustmentRepository repository, int id) async {
  final reason = TextEditingController();
  try {
    return await showTransactionDialog<bool>(context, (_) => EntityEditor(
      config: EntityEditorConfig(
        titleKey: AdjustmentKeys.reverse, saveLabelKey: AdjustmentKeys.reverse,
        changes: reason, isDirty: () => reason.text.trim().isNotEmpty,
        builder: (_, scope) => FormSection(children: [
          AppTextField(controller: reason, labelKey: AdjustmentKeys.reverseReason,
            isRequired: true, maxLines: 3, enabled: !scope.busy),
        ]),
        onSave: () async {
          if (!access.can(AdjustmentAccess.manage)) return const EntityEditorFailure(ErrorKeys.permission);
          if (reason.text.trim().isEmpty) return const EntityEditorFailure(ErrorKeys.validation);
          if (!await showConfirmDialog(context, titleKey: AdjustmentKeys.reverse,
            messageKey: AdjustmentKeys.confirmReverse, severity: ConfirmDialogSeverity.warning)) return null;
          if (!access.can(AdjustmentAccess.manage)) return const EntityEditorFailure(ErrorKeys.permission);
          final current = await repository.detail(id);
          final row = current.fold((_) => null, (r) => r);
          if (row == null || !row.canReverse) return const EntityEditorFailure(ErrorKeys.validation);
          if (!access.can(AdjustmentAccess.manage)) return const EntityEditorFailure(ErrorKeys.permission);
          final result = await repository.reverse(id, reason.text);
          return result.fold((f) => EntityEditorFailure(f.messageKey), (_) => const EntityEditorSuccess(true));
        },
      ),
    ));
  } finally {
    reason.dispose();
  }
}
