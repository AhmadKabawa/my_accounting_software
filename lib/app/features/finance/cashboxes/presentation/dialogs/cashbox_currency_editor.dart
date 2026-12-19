import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/widgets/cashbox_reference_picker.dart';

class CashboxCurrencyEditor extends StatefulWidget {
  const CashboxCurrencyEditor({super.key, required this.cubit});
  final CashboxCurrenciesCubit cubit;
  @override
  State<CashboxCurrencyEditor> createState() => _CashboxCurrencyEditorState();
}

class _CashboxCurrencyEditorState extends State<CashboxCurrencyEditor> {
  CashboxReference? _currency;
  bool _busy = false;
  bool _dirty = false;
  AppKey? _error;

  Future<void> _save() async {
    final currency = _currency;
    if (_busy || currency == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.cubit.add(currency.id);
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
    return AppFormDialog(
      titleKey: CashboxKeys.newCurrency,
      dirty: _dirty,
      busy: _busy,
      saveEnabled: _currency != null && cubit.cashbox.active &&
          cubit.access.canWriteBranch(cubit.cashbox.draft.branchId),
      errorKey: _error,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.raw(cubit.cashbox.draft.name),
          CashboxReferencePicker(
            repository: cubit.repository,
            access: cubit.access,
            kind: CashboxReferenceKind.currency,
            selected: _currency,
            enabled: !_busy,
            onChanged: (value) => setState(() {
              _currency = value;
              _dirty = true;
              _error = null;
            }),
          ),
        ],
      ),
    );
  }
}

