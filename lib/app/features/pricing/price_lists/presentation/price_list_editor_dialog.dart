import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker_adapter.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_form_layout.dart';

class PriceListEditorDialog extends StatefulWidget {
  const PriceListEditorDialog({
    super.key,
    this.item,
    this.seed,
    required this.duplicate,
    required this.currencies,
  });
  final PriceList? item;
  final PriceList? seed;
  final bool duplicate;
  final List<PricingLookupOption> currencies;
  @override
  State<PriceListEditorDialog> createState() => _PriceListEditorDialogState();
}

class _PriceListEditorDialogState extends State<PriceListEditorDialog> {
  late final CrudEditorFields _fields;
  int? _currencyId;
  int? _initialCurrencyId;
  String _type = 'retail';
  late final String _initialType;
  bool _active = true;
  late final bool _initialActive;
  final Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final row = widget.item ?? widget.seed;
    _fields = CrudEditorFields(
      initialValues: {
        'name': row?.name ?? '',
        'code': widget.duplicate ? '' : row?.code ?? '',
      },
    );
    final baseCurrencyId = widget.currencies
        .where((item) => item.isBase)
        .firstOrNull
        ?.id;
    _currencyId = _initialCurrencyId = baseCurrencyId;
    _type = _initialType = row?.priceType ?? 'retail';
    _active = _initialActive = row?.isActive ?? true;
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  bool get _extraDirty => _type != _initialType || _active != _initialActive;

  Future<void> _save() async {
    final currency = _currencyId;
    if (currency == null) {
      setState(
        () => _errors['currency'] = PricingKeys.required.tr(context: context),
      );
      return;
    }
    if (!mounted) return;
    await context.read<PriceListFormCubit>().save(
      id: widget.item?.id,
      draft: PriceListDraft(
        name: _fields['name'].text,
        code: _fields['code'].text,
        currencyId: currency,
        priceType: _type,
        isActive: _active,
      ),
    );
  }

  VoidCallback? _clearAll() {
    final currencyId = _currencyId;
    final type = _type;
    final active = _active;
    final errors = Map<String, String>.from(_errors);
    setState(() {
      _currencyId = _initialCurrencyId;
      _type = 'retail';
      _active = true;
      _errors.clear();
    });
    return () => setState(() {
      _currencyId = currencyId;
      _type = type;
      _active = active;
      _errors
        ..clear()
        ..addAll(errors);
    });
  }

  @override
  Widget build(BuildContext context) =>
      CrudEditorDialog<
        PriceListFormCubit,
        PriceListFormStatus,
        PriceListFormEffect
      >(
        cubit: context.read<PriceListFormCubit>(),
        fields: _fields,
        mode: widget.duplicate
            ? CrudEditorMode.duplicate
            : widget.item == null
            ? CrudEditorMode.add
            : CrudEditorMode.edit,
        labels: const CrudEditorLabels(
          addTitle: PricingKeys.addList,
          editTitle: PricingKeys.editList,
          duplicateTitle: PricingKeys.duplicateList,
          subtitle: PricingKeys.subtitle,
          save: PricingKeys.save,
          cancel: PricingKeys.cancel,
        ),
        isSaving: (s) => s == PriceListFormStatus.saving,
        outcome: (e) => switch (e) {
          PriceListSavedEffect(:final item) => CrudEditorSuccess(item.id),
          PriceListSaveFailedEffect(:final failure) => CrudEditorFailure(
            failure.messageKey,
          ),
        },
        onFailure: (e) {
          if (e is PriceListSaveFailedEffect && e.field != null)
            setState(
              () =>
                  _errors[e.field!] = e.failure.messageKey.tr(context: context),
            );
        },
        onSave: _save,
        extraDirty: _extraDirty,
        onReset: () => setState(() {
          _currencyId = _initialCurrencyId;
          _type = _initialType;
          _active = _initialActive;
          _errors.clear();
        }),
        onClearAll: _clearAll,
        builder: (context, scope) => Column(
          children: [
            AppTextField(
              controller: _fields['name'],
              labelKey: PricingKeys.entityName,
              onChanged: (_) => setState(() {
                _errors.remove('name');
              }),
              validator: (v) => AppValidator.validate(
                v,
                [ValidationRule.required, ValidationRule.maxLength],
                params: {ValidationRule.maxLength: 100},
              ),
            ),
            PricingFieldRow(
              first: AppTextField(
                controller: _fields['code'],
                labelKey: PricingKeys.code,
                readOnly: widget.item != null,
                onChanged: (_) => setState(() {
                  _errors.remove('code');
                }),
                textDirection: TextDirection.ltr,
                validator: (v) =>
                    _errors['code'] ??
                    AppValidator.validate(
                      v,
                      [ValidationRule.required, ValidationRule.maxLength],
                      params: {ValidationRule.maxLength: 50},
                    ),
              ),
              second: CoreEntityPickerField<String>(
                label: PricingKeys.type.tr(context: context),
                clearable: false,
                options: [
                  AppEntityOption(
                    value: 'retail',
                    label: PricingKeys.retail.tr(context: context),
                  ),
                  AppEntityOption(
                    value: 'wholesale',
                    label: PricingKeys.wholesale.tr(context: context),
                  ),
                  AppEntityOption(
                    value: 'special',
                    label: PricingKeys.special.tr(context: context),
                  ),
                ],
                selected: [_type],
                onChanged: (values) {
                  if (values.isNotEmpty) setState(() => _type = values.first);
                  scope.clearFailure();
                },
              ),
            ),
            AppEntityPickerAdapter<int>(
              label: PricingKeys.baseCurrency.tr(context: context),
              options: [
                for (final c in widget.currencies.where((item) => item.isBase))
                  AppEntityOption(value: c.id, label: c.label, code: c.code),
              ],
              selected: _currencyId == null ? const [] : [_currencyId!],
              enabled: false,
              readOnly: true,
              errorText: _errors['currency'],
              onChanged: (_) {},
            ),
            AppSwitch(
              value: _active,
              labelKey: PricingKeys.isActive,
              onChanged: (v) {
                if (widget.item?.isDefault == true && !v) {
                  setState(
                    () => _errors['isActive'] = PricingKeys
                        .defaultCannotDeactivate
                        .tr(context: context),
                  );
                  return;
                }
                setState(() {
                  _active = v;
                  _errors.remove('isActive');
                });
              },
            ),
            if (_errors['isActive'] != null) AppText.raw(_errors['isActive']!),
          ],
        ),
      );
}
