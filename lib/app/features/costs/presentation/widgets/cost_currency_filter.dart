import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostCurrencyFilter extends StatelessWidget {
  const CostCurrencyFilter({
    super.key,
    required this.list,
    required this.lookup,
  });

  final CostsListCubit list;
  final CostsFormCubit lookup;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<CostsListCubit, PagedListState<CostEntry, CostsQuery>, int?>(
        bloc: list,
        selector: (state) => state.query.currencyId,
        builder: (context, currencyId) =>
            BlocBuilder<CostsFormCubit, CostsFormStatus>(
              bloc: lookup,
              builder: (context, status) =>
                  CoreEntityPickerField<int>.fromSource(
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
                    onChanged: (values) => list.setCurrency(values.firstOrNull),
                  ),
            ),
      );
}
