import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/keys/money_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/costs/domain/cost_input_validator.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostMoneyField extends StatelessWidget {
  const CostMoneyField({
    super.key,
    required this.controller,
    required this.manualController,
    required this.reasonController,
    required this.cubit,
    required this.currencyId,
    required this.enabled,
    required this.onCurrencyChanged,
    required this.onAmountChanged,
  });

  final TextEditingController controller, manualController, reasonController;
  final CostsFormCubit cubit;
  final int? currencyId;
  final bool enabled;
  final ValueChanged<int> onCurrencyChanged;
  final ValueChanged<String> onAmountChanged;

  AppMoneyQuote? get _quote {
    final base = cubit.currencies.where((c) => c.isBase).firstOrNull;
    final fx = cubit.effectiveQuote(reasonController.text);
    if (base == null || fx == null || fx.currencyId != currencyId) return null;
    final equivalent = fx.equivalent(controller.text, base.id);
    if (equivalent == null) return null;
    final rounding = MoneyRounding.fromCurrencyRow(
      decimalPlaces: base.decimalPlaces,
      roundingIncrement: base.roundingIncrement,
      roundingMethod: base.roundingMethod,
    );
    return AppMoneyQuote(
      side: switch (fx.side) {
        'BUY' => MoneyKeys.buy,
        'SELL' => MoneyKeys.sell,
        'MANUAL' => MoneyKeys.manual,
        _ => MoneyKeys.book,
      },
      quoteText: fx.quote.toString(),
      equivalent: equivalent,
      equivalentCurrency: CurrencyDisplay.fromRounding(rounding, currencyId: base.id, label: base.code),
      source: fx.source,
      stale: fx.stale,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [AppMoneyInput(
    controller: controller,
    amountLabel: CostsKeys.averageCost,
    currencyLabel: CostsKeys.currency,
    currencyId: currencyId,
    quote: _quote,
    baseCurrencyId: cubit.currencies.where((c) => c.isBase).firstOrNull?.id,
    currencies: [
      for (final currency in cubit.currencies)
        AppEntityOption<int>(
          value: currency.id,
          label: currency.label,
          code: currency.code,
        ),
    ],
    currencyLoading: cubit.currencies.isEmpty &&
        cubit.currenciesFailure == null,
    currencyError: cubit.currenciesFailure?.messageKey.tr(context: context),
    enabled: enabled,
    onCurrencyChanged: onCurrencyChanged,
    validator: (value) =>
        CostInputValidator.validateCost(value ?? '') == null
            ? null
            : CostsKeys.invalidCost.tr(context: context),
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
    ],
    onAmountChanged: onAmountChanged,
  ),
  if (cubit.fxQuote?.currencyId == currencyId && cubit.fxQuote != null &&
      sl<AccessCubit>().can(Permissions.fxRates.manual))
    AppTextField(
      controller: manualController,
      labelKey: CostsKeys.manualCostRate,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (value) {
        cubit.manualRate = value;
        onAmountChanged(controller.text);
      },
    ),
  ],
  );
}
