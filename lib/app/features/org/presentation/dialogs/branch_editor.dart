import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'org_editor_helpers.dart';

Future<Branch?> showBranchEditor(
  BuildContext context, {
  Branch? original,
  required Future<Either<Failure, Branch>> Function(BranchDraft) save,
}) {
  final access = context.read<AccessCubit>();
  return showAppFormDialog<Branch>(
    context,
    (_) => BlocProvider.value(
      value: access,
      child: BranchEditor(original: original, save: save),
    ),
  );
}

class BranchEditor extends StatefulWidget {
  const BranchEditor({super.key, this.original, required this.save});
  final Branch? original;
  final Future<Either<Failure, Branch>> Function(BranchDraft) save;

  @override
  State<BranchEditor> createState() => _BranchEditorState();
}

class _BranchEditorState extends State<BranchEditor> {
  late final _code = TextEditingController(text: widget.original?.code);
  late final _name = TextEditingController(text: widget.original?.name);
  late final _address = TextEditingController(text: widget.original?.address);
  late final _phone = TextEditingController(text: widget.original?.phone);
  late final _changes = Listenable.merge([_code, _name, _address, _phone]);
  late final BranchDraft _initial;

  @override
  void initState() {
    super.initState();
    _initial = _draft;
  }

  BranchDraft get _draft => BranchDraft(
    code: _code.text.trim(),
    name: _name.text.trim(),
    address: _address.text.trim(),
    phone: _phone.text.trim(),
  );

  @override
  void dispose() {
    for (final controller in [_code, _name, _address, _phone]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final access = OrgAccess(context.watch<AccessCubit>());
    final original = widget.original;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: original == null ? OrgKeys.addBranch : OrgKeys.editBranch,
        isEditing: original != null,
        requireDirtyToSave: original != null,
        changes: _changes,
        canSave: original == null
            ? access.manage
            : access.canWrite(original.id),
        isDirty: () => _draft != _initial,
        onSave: () async => (await widget.save(
          _draft,
        )).fold(orgEditorFailure, EntityEditorSuccess.new),
        builder: (context, scope) => FormSection(
          title: OrgKeys.details,
          children: [
            FormFieldRow(
              children: [
                AppTextField(
                  controller: _code,
                  labelKey: OrgKeys.code,
                  fieldWidth: AppFieldWidth.small,
                  readOnly: original != null || scope.busy,
                  onChanged: (_) => scope.clearFailure(),
                  validator: (value) =>
                      orgFieldValidation(context, scope, value, 50),
                ),
                AppTextField(
                  controller: _name,
                  labelKey: OrgKeys.name,
                  readOnly: scope.busy,
                  validator: (value) => validateOrgText(context, value, 150),
                ),
              ],
            ),
            if (original != null) const AppText(OrgKeys.codeLocked),
            FormFieldRow(
              children: [
                AppTextField(
                  controller: _phone,
                  labelKey: OrgKeys.phone,
                  readOnly: scope.busy,
                  validator: (value) =>
                      validateOrgText(context, value, 50, mandatory: false),
                ),
                AppTextField(
                  controller: _address,
                  labelKey: OrgKeys.address,
                  readOnly: scope.busy,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
