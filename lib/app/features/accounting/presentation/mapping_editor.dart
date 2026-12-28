import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'editor_guard.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/accounting_failure_keys.dart';
import '../domain/accounting_models.dart';
import 'accounting_cubit.dart';
import 'localization/accounting_keys.dart';

Future<Object?> showMappingEditor(
  BuildContext context, AccountingCubit cubit, AccountingSnapshot snapshot, String key, {
  AccountMapping? existing, bool branchOverride = false,
}) {
  final guard = AccountingEditorGuard(UnsavedChangesGuardScope.maybeOf(context));
  return showTransactionDialog<Object?>(
  context, (_) => BlocBuilder<AccessCubit, AccessState>(
    bloc: cubit.access,
    builder: (_, _) => MappingEditor(
      cubit: cubit, snapshot: snapshot, mappingKey: key,
      existing: existing, branchOverride: branchOverride, guard: guard,
    ),
  ),
);
}

class MappingEditor extends StatefulWidget {
  const MappingEditor({
    super.key, required this.cubit, required this.snapshot,
    required this.mappingKey, required this.branchOverride, required this.guard, this.existing,
  });
  final AccountingEditorGuard guard;
  final AccountingCubit cubit;
  final AccountingSnapshot snapshot;
  final String mappingKey;
  final bool branchOverride;
  final AccountMapping? existing;
  @override
  State<MappingEditor> createState() => _MappingEditorState();
}

class _MappingEditorState extends State<MappingEditor> {
  late int? _branch = widget.existing?.branchId;
  late int? _account = widget.existing?.accountId;

  bool get _dirty => _branch != widget.existing?.branchId || _account != widget.existing?.accountId;

  void _syncGuard() => widget.guard.sync(context, _dirty);

  @override
  void dispose() {
    widget.guard.unregister();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: widget.branchOverride ? AccountingKeys.addOverride : AccountingKeys.setGlobal,
      subtitleKey: mappingTitle(widget.mappingKey),
      isEditing: widget.existing != null,
      isDirty: () => _dirty,
      canSave: widget.cubit.canManage,
      onSave: () async {
        if (_account == null || (widget.branchOverride && _branch == null)) {
          return const EntityEditorFailure(AccountingFailureKeys.invalidMapping);
        }
        widget.guard.busy = true;
        _syncGuard();
        final result = await widget.cubit.upsert(
          AccountMapping(widget.mappingKey, _branch, _account!),
          original: widget.existing,
        ).whenComplete(() {
          widget.guard.busy = false;
          if (mounted) _syncGuard();
        });
        if (result.isRight()) widget.guard.unregister();
        return result.fold((failure) => EntityEditorFailure(failure.messageKey), EntityEditorSuccess.new);
      },
      builder: (context, scope) => FormSection(children: [
        if (widget.branchOverride)
          CoreEntityPickerField<int>.fromSource(
            label: AccountingKeys.branch.tr(context: context),
            source: EntityPickerSource<int>(
              canRead: widget.cubit.canRead, canQuickAdd: false,
              unknownItemLabel: AccountingKeys.unknownReference.tr(context: context),
              options: [
                for (final branch in widget.cubit.access.state.snapshot?.viewableBranches ?? [])
                  if (branch.canOperate && (branch.id == widget.existing?.branchId ||
                      !widget.snapshot.mappings.any((row) => row.key == widget.mappingKey && row.branchId == branch.id)))
                    AppEntityOption(value: branch.id, label: branch.name, subtitle: branch.code),
              ],
            ),
            selected: [if (_branch != null) _branch!],
            isRequired: true, clearable: false,
            enabled: !scope.busy && widget.existing == null && widget.cubit.canManage,
            onChanged: (ids) {
              setState(() => _branch = ids.firstOrNull);
              _syncGuard();
              scope.changed();
              scope.clearFailure();
            },
          ),
        CoreEntityPickerField<int>.fromSource(
          label: AccountingKeys.account.tr(context: context),
          source: EntityPickerSource<int>(
            canRead: widget.cubit.canRead, canQuickAdd: false,
            unknownItemLabel: AccountingKeys.unknownReference.tr(context: context),
            options: [
              for (final account in widget.snapshot.postingAccounts)
                AppEntityOption(value: account.id, label: account.name, subtitle: account.code),
            ],
          ),
          selected: [if (_account != null) _account!],
          isRequired: true, clearable: false,
          enabled: !scope.busy && widget.cubit.canManage,
          onChanged: (ids) {
            setState(() => _account = ids.firstOrNull);
            _syncGuard();
              scope.changed();
            scope.clearFailure();
          },
        ),
      ]),
    ),
  );
}
