import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/widgets/bank_reference_picker.dart';

class BankAccountEditor extends StatefulWidget {
  const BankAccountEditor({super.key, required this.cubit, this.original});
  final BankAccountsCubit cubit;
  final BankAccount? original;

  @override
  State<BankAccountEditor> createState() => _BankAccountEditorState();
}

class _BankAccountEditorState extends State<BankAccountEditor> {
  late final TextEditingController _name, _number;
  BankReference? _branch, _currency;
  bool _globalSelected = false;
  bool _busy = false;
  bool _dirty = false;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _number = TextEditingController(text: widget.original?.draft.number);
    _branch = widget.original?.branch;
    _currency = widget.original?.currency;
  }

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    super.dispose();
  }

  void _changed() => setState(() {
    _dirty = true;
    _error = null;
  });

  Future<void> _save() async {
    if (_busy) return;
    final original = widget.original;
    final draft = BankAccountDraft(
      bankId: widget.cubit.bank.id,
      currencyId: original?.draft.currencyId ?? _currency?.id ?? 0,
      branchId: original == null ? _branch?.id : original.draft.branchId,
      name: _name.text,
      number: _number.text,
    );
    if (!draft.isValid || original == null && !_globalSelected && _branch == null) {
      setState(() => _error = BankKeys.invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.cubit.save(draft, original: original);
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
    final original = widget.original;
    final cubit = widget.cubit;
    return AppFormDialog(
      titleKey: original == null ? BankKeys.newAccount : BankKeys.edit,
      isEditing: original != null,
      dirty: _dirty,
      busy: _busy,
      saveEnabled: (original != null || _globalSelected || _branch != null) &&
          cubit.access.canWriteAccount(
        original == null ? _branch?.id : original.draft.branchId,
      ),
      errorKey: _error,
      onSave: _save,
      child: Form(
        onChanged: _changed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(cubit.bank.draft.name),
            AppTextField(controller: _name, labelKey: BankKeys.accountName,
              enabled: !_busy),
            AppTextField(controller: _number, labelKey: BankKeys.number,
              enabled: !_busy),
            if (original == null) ...[
              BankReferencePicker(
                repository: cubit.repository, access: cubit.access,
                kind: BankReferenceKind.branch, selected: _branch,
                enabled: !_busy,
                onChanged: (value) {
                  _branch = value;
                  _globalSelected = false;
                  _changed();
                },
              ),
              AppButton(
                BankKeys.global,
                icon: _globalSelected ? AppIcons.check : AppIcons.add,
                variant: _globalSelected
                    ? AppButtonVariant.primary : AppButtonVariant.outlined,
                onPressed: _busy ? null : () {
                  _globalSelected = !_globalSelected;
                  if (_globalSelected) _branch = null;
                  _changed();
                },
              ),
              BankReferencePicker(
                repository: cubit.repository, access: cubit.access,
                kind: BankReferenceKind.currency, selected: _currency,
                enabled: !_busy,
                onChanged: (value) {
                  _currency = value;
                  _changed();
                },
              ),
            ] else ...[
              const AppText(BankKeys.sourceFixed),
              const AppText(BankKeys.branch),
              if (original.draft.branchId == null)
                const AppText(BankKeys.global)
              else if (_branch == null)
                const AppText(BankKeys.unknown)
              else
                AppText.raw(_branch!.name),
              const AppText(BankKeys.currency),
              if (_currency == null)
                const AppText(BankKeys.unknown)
              else
                AppText.raw(_currency!.name),
            ],
          ],
        ),
      ),
    );
  }
}

