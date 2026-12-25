import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

class CurrencyPickerField extends StatelessWidget {
  const CurrencyPickerField({
    super.key,
    required this.labelKey,
    required this.value,
    required this.onChanged,
    this.activeOnly = true,
    this.excludeBase = false,
    this.errorText,
    this.loadErrorKey = ExchangeRatesKeys.currenciesLoadError,
    this.fieldWidth,
  });

  final AppKey labelKey;
  final int? value;
  final ValueChanged<int?> onChanged;
  final bool activeOnly;
  final bool excludeBase;
  final String? errorText;
  final AppKey loadErrorKey;
  final AppFieldWidth? fieldWidth;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CurrencyOptionsCubit, CurrencyOptionsState>(
        builder: (context, state) => CoreEntityPickerField<int>.fromSource(
          label: labelKey.tr(context: context),
          selected: value == null ? const [] : [value!],
          clearable: true,
          fieldWidth: fieldWidth,
          source: EntityPickerSource<int>(
            canRead: state.canRead,
            options: [
              for (final currency in state.options)
                if ((!activeOnly || currency.isActive) &&
                    (!excludeBase || !currency.isBase))
                  AppEntityOption(
                    value: currency.id,
                    label: currency.name,
                    code: currency.code,
                  ),
            ],
            isLoading: state.loading,
            loadError: state.error == null
                ? null
                : loadErrorKey.tr(context: context),
            onRetry: () => context.read<CurrencyOptionsCubit>().load(),
          ),
          errorText: errorText ??
              (state.canRead
                  ? null
                  : ErrorKeys.permission.tr(context: context)),
          onChanged: (values) =>
              onChanged(values.isEmpty ? null : values.first),
        ),
      );
}
