import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';

class CurrencyCountryPickerField extends StatelessWidget {
  const CurrencyCountryPickerField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onDirty,
    this.readOnly = false,
    this.errorText,
  });
  final int? value;
  final ValueChanged<int?> onChanged;
  final VoidCallback onDirty;
  final bool readOnly;
  final String? errorText;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CountryPickerCubit, CountryPickerState>(
        builder: (context, state) {
          final access = context.watch<AccessCubit>();
          return CoreEntityPickerField<int>(
            label: CurrenciesKeys.country.tr(context: context),
            hint: CurrenciesKeys.chooseCountry.tr(context: context),
            options: [
              for (final c in state.options)
                AppEntityOption(
                  value: c.id,
                  label: c.name,
                  code: c.code,
                  isActive: c.isActive,
                ),
            ],
            selected: value == null ? const [] : [value!],
            readOnly: readOnly,
            errorText: errorText,
            isLoading: state.loading,
            loadError: state.error == null
                ? null
                : CurrenciesKeys.countryLoadError.tr(context: context),
            onRetry: () => context.read<CountryPickerCubit>().search(''),
            onChanged: (ids) {
              onChanged(ids.isEmpty ? null : ids.first);
              onDirty();
            },
            onQueryChanged: (q, _, __, ___) =>
                context.read<CountryPickerCubit>().search(q),
            quickAdd: AppEntityQuickAdd<int>(
              label: CurrenciesKeys.addCountry.tr(context: context),
              onAdd: (pickerContext, name) async {
                final id = await sl<QuickCreateLauncher>().launch(
                  QuickCreateKind.country,
                  initialName: name,
                );
                if (id == null) return null;
                final c = await pickerContext
                    .read<CountryPickerCubit>()
                    .loadById(id);
                return c == null
                    ? null
                    : AppEntityOption(
                        value: c.id,
                        label: c.name,
                        code: c.code,
                        isActive: c.isActive,
                      );
              },
            ),
            canQuickAdd: !readOnly && access.can(Permissions.masterData.manage),
            unknownItemLabel: CurrenciesKeys.countryUnknown.tr(
              context: context,
            ),
          );
        },
      );
}
