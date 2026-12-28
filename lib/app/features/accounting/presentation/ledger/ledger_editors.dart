import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:dartz/dartz.dart' show unit;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/ledger_failure_keys.dart';
import '../editor_guard.dart';
import '../localization/ledger_keys.dart';
import 'ledger_access.dart';
import 'ledger_detail_cubit.dart';
import 'ledger_list_cubit.dart';

Future<void> showGenerateYear(BuildContext context, PeriodListCubit cubit) async {
  final result = await _showLedgerEditor(
    context, cubit.access, LedgerKeys.generate, LedgerKeys.year,
    canSave: () => cubit.access.can(LedgerAccess.manage),
    validate: (value) {
      final year = int.tryParse(value.trim());
      return year == null || year < 1 || year > 9998 ? LedgerFailureKeys.invalidYear : null;
    },
    submit: (value) async => (await cubit.generateYear(int.tryParse(value.trim()))).fold(
      (f) => EntityEditorFailure(f.messageKey), EntityEditorSuccess.new),
  );
  if (result is int && context.mounted) {
    await showConfirmDialog(context,
      titleKey: LedgerKeys.generationResult,
      messageKey: result == 0 ? LedgerKeys.exists : LedgerKeys.created,
      messageArgs: {'count': '$result'},
      confirmLabelKey: LedgerKeys.done,
    );
  }
}

Future<void> showReverseEditor(BuildContext context, JournalDetailCubit cubit) async {
  await _showLedgerEditor(
    context, cubit.access, LedgerKeys.reverse, LedgerKeys.reason,
    canSave: () => cubit.canPost && !cubit.ambiguous,
    confirm: LedgerKeys.reverseConfirm,
    validate: (value) => value.trim().isEmpty ? LedgerFailureKeys.reasonRequired : null,
    submit: (value) async => (await cubit.reverse(value)).fold(
      (f) => EntityEditorFailure(f.messageKey), (_) => const EntityEditorSuccess(unit)),
  );
}

Future<Object?> _showLedgerEditor(
  BuildContext context, AccessCubit access, AppKey title, AppKey field, {
  required bool Function() canSave,
  required AppKey? Function(String) validate,
  required Future<EntityEditorOutcome> Function(String) submit,
  AppKey? confirm,
}) {
  final guard = AccountingEditorGuard(UnsavedChangesGuardScope.maybeOf(context));
  return showTransactionDialog<Object?>(context, (_) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, _) => _LedgerEditor(title: title, field: field, guard: guard,
      canSave: canSave, validate: validate, submit: submit, confirm: confirm),
  ));
}

class _LedgerEditor extends StatefulWidget {
  const _LedgerEditor({required this.title, required this.field, required this.guard,
    required this.canSave, required this.validate, required this.submit, this.confirm});
  final AppKey title, field;
  final AccountingEditorGuard guard;
  final bool Function() canSave;
  final AppKey? Function(String) validate;
  final Future<EntityEditorOutcome> Function(String) submit;
  final AppKey? confirm;
  @override
  State<_LedgerEditor> createState() => _LedgerEditorState();
}

class _LedgerEditorState extends State<_LedgerEditor> {
  final _value = TextEditingController();
  bool get dirty => _value.text.isNotEmpty;
  void _sync() => widget.guard.sync(context, dirty);

  @override
  void initState() {
    super.initState();
    _value.addListener(_sync);
  }
  @override
  void dispose() {
    widget.guard.unregister();
    _value.removeListener(_sync);
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EntityEditor(config: EntityEditorConfig(
    titleKey: widget.title, saveLabelKey: widget.title, changes: _value,
    isDirty: () => dirty, requireDirtyToSave: true, canSave: widget.canSave(),
    onSave: () async {
      if (widget.confirm != null) {
        final yes = await showConfirmDialog(context, titleKey: widget.title,
          messageKey: widget.confirm!, severity: ConfirmDialogSeverity.warning);
        if (!yes || !context.mounted) return null;
      }
      widget.guard.busy = true;
      _sync();
      try {
        final result = await widget.submit(_value.text);
        if (result is EntityEditorSuccess) {
          _value.clear();
          widget.guard.unregister();
        }
        return result;
      } finally {
        widget.guard.busy = false;
        if (mounted) _sync();
      }
    },
    builder: (context, scope) => FormSection(children: [
      AppTextField(controller: _value, labelKey: widget.field, isRequired: true,
        enabled: !scope.busy && widget.canSave(),
        validator: (text) => widget.validate(text ?? '')?.tr(context: context),
        onChanged: (_) => scope.clearFailure()),
    ]),
  ));
}
