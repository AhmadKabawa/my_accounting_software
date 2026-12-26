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

Future<bool?> reverseAdjustmentDialog(
  BuildContext context,
  AccessCubit access,
  AdjustmentRepository repository,
  int id,
) => showTransactionDialog<bool>(
  context,
  (_) => _ReverseEditor(access: access, repository: repository, id: id),
);

class _ReverseEditor extends StatefulWidget {
  const _ReverseEditor({
    required this.access,
    required this.repository,
    required this.id,
  });
  final AccessCubit access;
  final AdjustmentRepository repository;
  final int id;

  @override
  State<_ReverseEditor> createState() => _ReverseEditorState();
}

class _ReverseEditorState extends State<_ReverseEditor> {
  final _reason = TextEditingController();

  Future<EntityEditorOutcome?> _submit() async {
    final reason = _reason.text.trim();
    if (!widget.access.can(AdjustmentAccess.manage)) {
      return const EntityEditorFailure(ErrorKeys.permission);
    }
    if (reason.isEmpty) {
      return const EntityEditorFailure(ErrorKeys.validation);
    }
    if (!await showConfirmDialog(
      context,
      titleKey: AdjustmentKeys.reverse,
      messageKey: AdjustmentKeys.confirmReverse,
      severity: ConfirmDialogSeverity.warning,
    )) {
      return null;
    }
    if (!mounted || !widget.access.can(AdjustmentAccess.manage)) {
      return const EntityEditorFailure(ErrorKeys.permission);
    }
    final current = await widget.repository.detail(widget.id);
    final failure = current.fold((f) => f, (_) => null);
    if (failure != null) return EntityEditorFailure(failure.messageKey);
    final row = current.fold((_) => null, (r) => r);
    if (row == null || (!row.canReverse && row.status != 'REVERSED')) {
      return const EntityEditorFailure(ErrorKeys.validation);
    }
    if (!mounted || !widget.access.can(AdjustmentAccess.manage)) {
      return const EntityEditorFailure(ErrorKeys.permission);
    }
    // Reconcile a lost successful reversal response without another RPC.
    if (row.status == 'REVERSED') return const EntityEditorSuccess(true);
    final result = await widget.repository.reverse(widget.id, reason);
    return result.fold(
      (f) => EntityEditorFailure(f.messageKey),
      (_) => const EntityEditorSuccess(true),
    );
  }

  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: AdjustmentKeys.reverse,
      saveLabelKey: AdjustmentKeys.reverse,
      changes: _reason,
      isDirty: () => _reason.text.trim().isNotEmpty,
      builder: (_, scope) => FormSection(
        children: [
          AppTextField(
            controller: _reason,
            labelKey: AdjustmentKeys.reverseReason,
            isRequired: true,
            maxLines: 3,
            enabled: !scope.busy,
          ),
        ],
      ),
      onSave: _submit,
    ),
  );

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }
}
