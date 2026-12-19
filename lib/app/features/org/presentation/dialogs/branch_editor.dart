import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';

import 'package:accounting_software/app/features/org/presentation/dialogs/org_editor_helpers.dart';

class BranchEditor extends StatefulWidget {
  const BranchEditor({super.key, required this.cubit, this.branch});

  final OrgCubit cubit;
  final Branch? branch;

  @override
  State<BranchEditor> createState() => _BranchEditorState();
}

class _BranchEditorState extends State<BranchEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final branch = widget.branch;
    _code = TextEditingController(text: branch?.code);
    _name = TextEditingController(text: branch?.name);
    _address = TextEditingController(text: branch?.address);
    _phone = TextEditingController(text: branch?.phone);
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _dirty => _code.text != (widget.branch?.code ?? '') ||
      _name.text != (widget.branch?.name ?? '') ||
      _address.text != (widget.branch?.address ?? '') ||
      _phone.text != (widget.branch?.phone ?? '');

  Future<void> _save() async {
    if (_busy || _form.currentState?.validate() != true) return;
    setState(() => _busy = true);
    final saved = await widget.cubit.saveBranch(
      BranchDraft(
        code: _code.text,
        name: _name.text,
        address: _address.text,
        phone: _phone.text,
      ),
      id: widget.branch?.id,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved != null) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<OrgCubit, OrgState>(
    bloc: widget.cubit,
    builder: (context, state) => AppFormDialog(
      titleKey: widget.branch == null ? OrgKeys.addBranch : OrgKeys.editBranch,
      isEditing: widget.branch != null,
      dirty: _dirty,
      busy: _busy || state.saving,
      saveEnabled: !_busy,
      onSave: _save,
      errorKey: state.writeFailure?.messageKey,
      child: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _code,
              labelKey: OrgKeys.code,
              readOnly: widget.branch != null,
              validator: (value) => validateOrgText(context, value, 50),
            ),
            if (widget.branch != null) const AppText(OrgKeys.codeLocked),
            AppTextField(
              controller: _name,
              labelKey: OrgKeys.name,
              validator: (value) => validateOrgText(context, value, 150),
            ),
            AppTextField(controller: _address, labelKey: OrgKeys.address),
            AppTextField(
              controller: _phone,
              labelKey: OrgKeys.phone,
              validator: (value) =>
                  validateOrgText(context, value, 50, mandatory: false),
            ),
          ],
        ),
      ),
    ),
  );
}

