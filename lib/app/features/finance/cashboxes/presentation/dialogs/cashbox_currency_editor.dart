import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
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
  Object? get _snapshot => _currency?.id;
  final Object? _initial = null;

  Future<EntityEditorOutcome> _save() async {
    final currency = _currency;
    if (currency == null || currency.id <= 0) return const EntityEditorFailure(CashboxKeys.invalid);
    final result = await widget.cubit.add(currency.id);
    return result.fold(
      (failure) => EntityEditorFailure(failure.messageKey),
      EntityEditorSuccess.new,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = widget.cubit;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: CashboxKeys.newCurrency,
        isDirty: () => _snapshot != _initial,
        canSave: cubit.cashbox.active && cubit.access.canWriteBranch(cubit.cashbox.draft.branchId),
        onSave: _save,
        builder: (context, scope) => FormSection(
        children: [
          AppText.raw(cubit.cashbox.draft.name),
          CashboxReferencePicker(
            repository: cubit.repository,
            access: cubit.access,
            kind: CashboxReferenceKind.currency,
            selected: _currency,
            enabled: !scope.busy,
            onChanged: (value) {
              setState(() => _currency = value);
              scope.clearFailure();
              scope.changed();
            },
          ),
        ],
        ),
      ),
    );
  }
}

