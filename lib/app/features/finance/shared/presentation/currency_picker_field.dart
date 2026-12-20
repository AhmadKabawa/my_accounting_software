import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

class CurrencyPickerField extends StatelessWidget {
  const CurrencyPickerField({
    super.key,
    required this.labelKey,
    required this.value,
    required this.onChanged,
    this.activeOnly = true,
    this.errorText,
    this.loadErrorKey = ExchangeRatesKeys.currenciesLoadError,
    this.fieldWidth = AppFieldWidth.small,
  });

  final AppKey labelKey;
  final int? value;
  final ValueChanged<int?> onChanged;
  final bool activeOnly;
  final String? errorText;
  final AppKey loadErrorKey;
  final AppFieldWidth? fieldWidth;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CurrencyOptionsCubit, CurrencyOptionsState>(
        builder: (context, state) => CoreEntityPickerField<int>.fromSource(
          label: labelKey.tr(context: context),
          fieldWidth: fieldWidth,
          selected: value == null ? const [] : [value!],
          source: EntityPickerSource<int>(
            options: [
              for (final currency in state.options)
                if (!activeOnly || currency.isActive)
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
          errorText: errorText,
          onChanged: (values) =>
              onChanged(values.isEmpty ? null : values.first),
        ),
      );
}
