import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/validation/currency_draft_validator.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currency_form_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/widgets/currency_country_picker_field.dart';

part 'currency_editor_dialog_form.dart';

class CurrencyEditorDialog extends StatefulWidget {
  const CurrencyEditorDialog({super.key, this.currency});
  final Currency? currency;
  @override
  State<CurrencyEditorDialog> createState() => _CurrencyEditorDialogState();
}

class _CurrencyEditorDialogState extends State<CurrencyEditorDialog> {
  late final CrudEditorFields _fields;
  int? _countryId, _initialCountry;
  late bool _active, _initialActive;
  late MoneyRoundingMethod _method, _initialMethod;
  TextEditingController get _code => _fields['code'];
  TextEditingController get _name => _fields['name'];
  TextEditingController get _symbol => _fields['symbol'];
  TextEditingController get _places => _fields['decimal_places'];
  TextEditingController get _increment => _fields['rounding_increment'];
  bool get _extraDirty =>
      _countryId != _initialCountry ||
      _active != _initialActive ||
      _method != _initialMethod;
  @override
  void initState() {
    super.initState();
    final c = widget.currency;
    _countryId = c?.countryId;
    _initialCountry = _countryId;
    _active = c?.isActive ?? true;
    _initialActive = _active;
    _method = MoneyRoundingMethod.fromCode(c?.roundingMethod ?? 'HALF_UP');
    _initialMethod = _method;
    _fields = CrudEditorFields(
      initialValues: {
        'code': c?.code ?? '',
        'name': c?.name ?? '',
        'symbol': c?.symbol ?? '',
        'decimal_places': '${c?.decimalPlaces ?? 2}',
        'rounding_increment': c?.roundingIncrement.toString() ?? '0',
      },
    );
    if (_countryId != null)
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<CountryPickerCubit>().loadById(_countryId!),
      );
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  void _changed(CrudEditorScope s) {
    s
      ..clearFailure()
      ..changed();
  }

  String? _placesError(String? v) =>
      CurrencyDraftValidator.decimalPlaces(v) == null
      ? null
      : CurrenciesKeys.decimalPlacesRange.tr(context: context);
  String? _incrementError(String? v) =>
      CurrencyDraftValidator.roundingIncrement(v) == null
      ? null
      : CurrenciesKeys.incrementInvalid.tr(context: context);
  Future<void> _save() => context.read<CurrencyFormCubit>().save(
    id: widget.currency?.id,
    draft: CurrencyDraft(
      code: _code.text.trim().toUpperCase(),
      name: _name.text.trim(),
      symbol: _symbol.text.trim().isEmpty ? null : _symbol.text.trim(),
      countryId: _countryId,
      decimalPlaces: int.parse(_places.text),
      roundingIncrement: Decimal.parse(_increment.text).toString(),
      roundingMethod: _method.code,
      isActive: _active,
    ),
  );
  @override
  Widget build(BuildContext context) => _buildForm(context, setState);
}
