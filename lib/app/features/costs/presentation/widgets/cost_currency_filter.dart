import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostCurrencyFilter extends StatelessWidget {
  const CostCurrencyFilter({
    super.key,
    required this.lookup,
    required this.currencyId,
    required this.onChanged,
  });

  final CostsFormCubit lookup;
  final int? currencyId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CostsFormCubit, CostsFormStatus>(
        bloc: lookup,
        builder: (context, status) => CoreEntityPickerField<int>.fromSource(
          label: CostsKeys.currency.tr(context: context),
          source: EntityPickerSource(
            options: [
              for (final currency in lookup.currencies)
                AppEntityOption(
                  value: currency.id,
                  label: currency.label,
                  code: currency.code,
                ),
            ],
            isLoading: status == CostsFormStatus.loadingCurrencies,
            loadError: lookup.currenciesFailure?.messageKey.tr(
              context: context,
            ),
            onRetry: lookup.loadCurrencies,
          ),
          selected: [?currencyId],
          onChanged: (values) => onChanged(values.firstOrNull),
        ),
      );
}
