import 'package:flutter/material.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/org/employees/data/employees_repository.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee_access.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';

part 'sections/employee_editor_fields.dart';

Future<bool> showEmployeeEditor(
  BuildContext context,
  EmployeesRepository repository,
  AccessCubit access, [
  Employee? employee,
]) async {
  if (!EmployeeAccess.canManage(access) ||
      (employee != null && !EmployeeAccess.canEdit(access))) {
    return false;
  }
  return await showAppFormDialog<bool>(
        context,
        (_) => EmployeeEditor(
          repository: repository,
          access: access,
          original: employee,
        ),
      ) ??
      false;
}

class EmployeeEditor extends StatefulWidget {
  const EmployeeEditor({
    super.key,
    required this.repository,
    required this.access,
    this.original,
  });
  final EmployeesRepository repository;
  final AccessCubit access;
  final Employee? original;
  @override
  State<EmployeeEditor> createState() => _EmployeeEditorState();
}

class _EmployeeEditorState extends State<EmployeeEditor> {
  late final _name = TextEditingController(text: widget.original?.party?.name);
  late final _phone = TextEditingController(
    text: widget.original?.party?.phone,
  );
  late final _code = TextEditingController(text: widget.original?.code);
  late final _job = TextEditingController(text: widget.original?.job);
  late int? _branch = widget.original == null
      ? EmployeeAccess.defaultBranch(widget.access)
      : widget.original?.branch ?? EmployeeAccess.defaultBranch(widget.access);
  late DateTime? _date = widget.original == null
      ? DateTime.now()
      : widget.original?.hireDate;
  late bool _active = widget.original?.active ?? true;
  bool _dirty = false;
  int? _linkedParty, _retainedParty;
  late final _requestId = widget.repository.newCreationRequest();
  bool get _mayCreateParty => EmployeeAccess.canCreateParty(widget.access);
  bool get _canSave =>
      _validBranch &&
      (widget.original != null
          ? EmployeeAccess.canEdit(widget.access)
          : _linkedParty != null || _mayCreateParty);
  late Future<Either<Failure, List<EmployeeParty>>> _parties = widget.repository
      .availableParties();
  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _code.dispose();
    _job.dispose();
    super.dispose();
  }

  bool get _validBranch =>
      _branch != null && EmployeeAccess.canOperate(widget.access, _branch!);
  String? _optional(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();
  void _changed() => setState(() => _dirty = true);
  Future<EntityEditorOutcome> _save() async {
    if (!_canSave || _name.text.trim().isEmpty) {
      return const EntityEditorFailure(EmployeeKeys.required);
    }
    final draft = EmployeeDraft(
      name: _name.text,
      phone: _optional(_phone),
      code: _optional(_code),
      job: _optional(_job),
      branch: _branch!,
      active: _active,
      hireDate: _date,
      linkPartyId: _linkedParty,
      requestId: widget.original == null ? _requestId : null,
    );
    final result = await widget.repository.save(
      draft,
      original: widget.original,
      authorized: () =>
          mounted &&
          _canSave &&
          (widget.original?.branch == null ||
              EmployeeAccess.canOperate(
                widget.access,
                widget.original!.branch!,
              )),
    );
    if (result.succeeded) return const EntityEditorSuccess(true);
    if (mounted && result.retainedPartyId != null) {
      setState(() => _retainedParty = result.retainedPartyId);
    }
    return EntityEditorFailure(
      result.failure?.messageKey ?? EmployeeKeys.missingPermissions,
    );
  }

  void _refreshParties() =>
      setState(() => _parties = widget.repository.availableParties());
  void _selectParty(int? id, List<EmployeeParty> parties) => setState(() {
    _linkedParty = id;
    final person = parties.where((p) => p.id == id).firstOrNull;
    _name.text = person?.name ?? '';
    _phone.text = person?.phone ?? '';
    _dirty = true;
  });

  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: widget.original == null ? EmployeeKeys.add : EmployeeKeys.edit,
      isEditing: widget.original != null,
      isDirty: () => _dirty,
      canSave: _canSave,
      onSave: _save,
      builder: (context, scope) {
        final enabled = !scope.busy;
        final linked =
            _linkedParty != null ||
            (widget.original == null && !_mayCreateParty);
        final branches =
            widget.access.state.snapshot?.branches.where(
              (b) => b.canView && b.canOperate,
            ) ??
            [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.mdLg,
          children: [
            if (!_validBranch) const AppText(EmployeeKeys.noBranch),
            if (widget.original == null &&
                !_mayCreateParty &&
                _linkedParty == null)
              const AppText(EmployeeKeys.linkRequired),
            if (_retainedParty != null)
              const AppText(EmployeeKeys.retainedParty),
            FormSection(
              title: EmployeeKeys.person,
              children: [
                if (widget.original == null) _personPicker(enabled),
                FormFieldRow(
                  children: [
                    _text(
                      _name,
                      EmployeeKeys.name,
                      AppFieldWidth.medium,
                      200,
                      enabled && !linked,
                      isRequired: true,
                    ),
                    _text(
                      _phone,
                      EmployeeKeys.phone,
                      AppFieldWidth.medium,
                      50,
                      enabled && !linked,
                    ),
                  ],
                ),
              ],
            ),
            FormSection(
              title: EmployeeKeys.work,
              children: [
                FormFieldRow(
                  children: [
                    _text(
                      _code,
                      EmployeeKeys.code,
                      AppFieldWidth.medium,
                      50,
                      enabled,
                    ),
                    _text(
                      _job,
                      EmployeeKeys.job,
                      AppFieldWidth.medium,
                      100,
                      enabled,
                    ),
                  ],
                ),
                FormFieldRow(
                  children: [
                    CoreEntityPickerField<int>(
                      label: EmployeeKeys.branch.tr(context: context),
                      fieldWidth: AppFieldWidth.medium,
                      enabled: enabled,
                      isRequired: true,
                      clearable: false,
                      selected: _branch == null ? const [] : [_branch!],
                      options: [
                        for (final b in branches)
                          AppEntityOption(value: b.id, label: b.name),
                      ],
                      onChanged: (ids) => setState(() {
                        _branch = ids.firstOrNull;
                        _dirty = true;
                      }),
                    ),
                    AppDatePickerField(
                      label: EmployeeKeys.hireDate,
                      fieldWidth: AppFieldWidth.medium,
                      value: _date,
                      clearable: true,
                      enabled: enabled,
                      onChanged: (date) => setState(() {
                        _date = date;
                        _dirty = true;
                      }),
                    ),
                  ],
                ),
                AppSwitch(
                  value: _active,
                  labelKey: EmployeeKeys.active,
                  onChanged: enabled
                      ? (value) => setState(() {
                          _active = value;
                          _dirty = true;
                        })
                      : null,
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
