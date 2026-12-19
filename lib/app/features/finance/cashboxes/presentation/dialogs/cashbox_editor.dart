import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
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
  bool _busy = false;
  bool _dirty = false;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _code = TextEditingController(text: widget.original?.draft.code);
    _branch = widget.original?.branch;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _changed() => setState(() {
    _dirty = true;
    _error = null;
  });

  Future<void> _save() async {
    if (_busy) return;
    final draft = CashboxDraft(
      branchId: widget.original?.draft.branchId ?? _branch?.id ?? 0,
      name: _name.text, code: _code.text,
    );
    if (!draft.isValid) {
      setState(() => _error = CashboxKeys.invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.cubit.save(draft, original: widget.original);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _busy = false;
        _error = failure.messageKey;
      }),
      (row) => Navigator.of(context).pop(row),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = widget.cubit;
    final original = widget.original;
    final id = original?.draft.branchId ?? _branch?.id;
    return AppFormDialog(
      titleKey: original == null ? CashboxKeys.newCashbox : CashboxKeys.edit,
      isEditing: original != null,
      dirty: _dirty,
      busy: _busy,
      saveEnabled: id != null && cubit.access.canWriteBranch(id),
      errorKey: _error,
      onSave: _save,
      child: Form(
        onChanged: _changed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(controller: _name, labelKey: CashboxKeys.name,
              enabled: !_busy),
            AppTextField(controller: _code, labelKey: CashboxKeys.code,
              enabled: !_busy),
            if (original == null)
              CashboxReferencePicker(
                repository: cubit.repository,
                access: cubit.access,
                kind: CashboxReferenceKind.branch,
                selected: _branch,
                enabled: !_busy,
                onChanged: (value) {
                  _branch = value;
                  _changed();
                },
              )
            else ...[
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

