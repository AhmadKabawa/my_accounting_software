import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';

class BankEditor extends StatefulWidget {
  const BankEditor({super.key, required this.cubit, this.original});
  final BanksListCubit cubit;
  final Bank? original;

  @override
  State<BankEditor> createState() => _BankEditorState();
}

class _BankEditorState extends State<BankEditor> {
  late final TextEditingController _name, _code;
  bool _busy = false;
  bool _dirty = false;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _code = TextEditingController(text: widget.original?.draft.code);
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final draft = BankDraft(name: _name.text, code: _code.text);
    if (!draft.isValid) {
      setState(() => _error = BankKeys.invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.cubit.save(draft, id: widget.original?.id);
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
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: widget.original == null ? BankKeys.newBank : BankKeys.edit,
    isEditing: widget.original != null,
    dirty: _dirty,
    busy: _busy,
    saveEnabled: widget.cubit.access.manageBanks,
    errorKey: _error,
    onSave: _save,
    child: Form(
      onChanged: () => setState(() {
        _dirty = true;
        _error = null;
      }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(controller: _name, labelKey: BankKeys.name,
            enabled: !_busy),
          AppTextField(controller: _code, labelKey: BankKeys.code,
            enabled: !_busy),
        ],
      ),
    ),
  );
}

