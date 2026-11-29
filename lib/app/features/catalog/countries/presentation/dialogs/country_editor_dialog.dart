import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_draft.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/country_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';

class CountryEditorDialog extends StatefulWidget {
  const CountryEditorDialog({super.key, this.country});
  final Country? country;

  @override
  State<CountryEditorDialog> createState() => _CountryEditorDialogState();
}

class _CountryEditorDialogState extends State<CountryEditorDialog> {
  late final CrudEditorFields _fields;
  late final bool _initialActive;
  bool _active = true;

  TextEditingController get _name => _fields['name'];
  TextEditingController get _code => _fields['code'];
  bool get _extraDirty => _active != _initialActive;

  @override
  void initState() {
    super.initState();
    final item = widget.country;
    _initialActive = item?.isActive ?? true;
    _active = _initialActive;
    _fields = CrudEditorFields(
      initialValues: {'name': item?.name ?? '', 'code': item?.code ?? ''},
    );
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await context.read<CountryFormCubit>().save(
      id: widget.country?.id,
      draft: CountryDraft(
        name: _name.text.trim(),
        code: _code.text.trim().toUpperCase(),
        isActive: widget.country == null || _active != _initialActive
            ? _active
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      CrudEditorDialog<CountryFormCubit, CountryFormState, CountryFormEffect>(
        cubit: context.read<CountryFormCubit>(),
        fields: _fields,
        mode: widget.country == null ? CrudEditorMode.add : CrudEditorMode.edit,
        labels: const CrudEditorLabels(
          addTitle: CountriesKeys.addTitle,
          editTitle: CountriesKeys.edit,
          duplicateTitle: CountriesKeys.edit,
          subtitle: CountriesKeys.title,
          save: CountriesKeys.save,
          cancel: CountriesKeys.cancel,
        ),
        isSaving: (state) => state is CountryFormSaving,
        extraDirty: _extraDirty,
        onReset: () => setState(() => _active = _initialActive),
        outcome: (effect) => switch (effect) {
          CountrySavedEffect() => const CrudEditorSuccess(),
          CountrySaveFailedEffect(:final messageKey) =>
            CrudEditorFailure(messageKey),
        },
        onSave: _save,
        builder: (context, scope) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _name,
              labelKey: CountriesKeys.name,
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return CountriesKeys.required.tr(context: context);
                }
                if (text.length > 120) {
                  return CountriesKeys.nameTooLong.tr(context: context);
                }
                return null;
              },
              onChanged: (_) => scope.clearFailure(),
            ),
            AppTextField(
              controller: _code,
              labelKey: CountriesKeys.code,
              textDirection: TextDirection.ltr,
              textCapitalization: TextCapitalization.characters,
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return CountriesKeys.required.tr(context: context);
                }
                if (text.length > 3) {
                  return CountriesKeys.codeTooLong.tr(context: context);
                }
                return null;
              },
              onChanged: (_) => scope.clearFailure(),
            ),
            AppSwitch(
              value: _active,
              labelKey: _active ? CountriesKeys.active : CountriesKeys.inactive,
              onChanged: (value) => setState(() => _active = value),
            ),
          ],
        ),
      );
}
).hasMatch(text.toUpperCase())) {
                  return CountriesKeys.codeFormat.tr(context: context);
                }
                return null;
              },
              onChanged: (_) => scope.clearFailure(),
            ),
            AppSwitch(
              value: _active,
              labelKey: _active ? CountriesKeys.active : CountriesKeys.inactive,
              onChanged: (value) => setState(() => _active = value),
            ),
          ],
        ),
      );
}
