import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/widgets/cashbox_reference_picker.dart';

class CashboxEditor extends StatefulWidget {
  const CashboxEditor({super.key, required this.cubit, this.original});
  final CashboxesListCubit cubit;
  final Cashbox? original;

  @override
  State<CashboxEditor> createState() => _CashboxEditorState();
}

class _CashboxEditorState extends State<CashboxEditor> {
  late final TextEditingController _name, _code;
  CashboxReference? _branch;
  Object? get _snapshot => (_name.text.trim(), _code.text.trim(), _branch?.id);
  late final Object? _initial;
  late final _changes = Listenable.merge([_name, _code]);

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _code = TextEditingController(text: widget.original?.draft.code);
    _branch = widget.original?.branch;
    _initial = _snapshot;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  VoidCallback? _restore() {
    final previous = (_name.text, _code.text, _branch);
    setState(() {
      _name.text = widget.original?.draft.name ?? '';
      _code.text = widget.original?.draft.code ?? '';
      _branch = widget.original?.branch;
    });
    return () => setState(() {
      _name.text = previous.$1;
      _code.text = previous.$2;
      _branch = previous.$3;
    });
  }

  Future<EntityEditorOutcome> _save() async {
    final draft = CashboxDraft(
      branchId: widget.original?.draft.branchId ?? _branch?.id ?? 0,
      name: _name.text, code: _code.text,
    );
    if (!draft.isValid) {
      return const EntityEditorFailure(CashboxKeys.invalid);
    }
    final result = await widget.cubit.save(draft, original: widget.original);
    return result.fold(
      (failure) => EntityEditorFailure(failure.messageKey),
      EntityEditorSuccess.new,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = widget.cubit;
    final original = widget.original;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: original == null ? CashboxKeys.newCashbox : CashboxKeys.edit,
        isEditing: original != null,
        requireDirtyToSave: original != null,
        changes: _changes,
        isDirty: () => _snapshot != _initial,
        canSave: original == null ? cubit.access.canManage && cubit.access.operatingBranchIds.isNotEmpty : cubit.access.canWriteBranch(original.draft.branchId),
        onRestoreOriginal: original == null ? null : _restore,
        onSave: _save,
        builder: (context, scope) => FormSection(
          children: [
            FormFieldRow(children: [
              AppTextField(controller: _name, labelKey: CashboxKeys.name,
                enabled: !scope.busy, onChanged: (_) => scope.clearFailure()),
              AppTextField(controller: _code, labelKey: CashboxKeys.code,
                helperKey: CashboxKeys.codeHint,
                fieldWidth: AppFieldWidth.small, enabled: !scope.busy,
                onChanged: (_) => scope.clearFailure()),
            ]),
            if (original == null) ...[
              CashboxReferencePicker(
                repository: cubit.repository,
                access: cubit.access,
                kind: CashboxReferenceKind.branch,
                selected: _branch,
                enabled: !scope.busy,
                onChanged: (value) {
                  _branch = value;
                  setState(() {});
                  scope.clearFailure();
                  scope.changed();
                },
              ),
              const AppText(
                CashboxKeys.branchHint,
                type: AppTextType.bodySmall,
              ),
            ] else ...[
              const AppText(CashboxKeys.sourceFixed),
              if (_branch == null)
                const AppText(CashboxKeys.unknown)
              else
                AppText.raw(_branch!.name),
            ],
          ],
        ),
      ),
    );
  }
}

