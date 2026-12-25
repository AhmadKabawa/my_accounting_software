import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_field.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/costs/domain/cost_input_validator.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostMoneyField extends StatelessWidget {
  const CostMoneyField({
    super.key,
    required this.controller,
    required this.cubit,
    required this.currencyId,
    required this.enabled,
    required this.onCurrencyChanged,
    required this.onAmountChanged,
  });

  final TextEditingController controller;
  final CostsFormCubit cubit;
  final int? currencyId;
  final bool enabled;
  final ValueChanged<int> onCurrencyChanged;
  final ValueChanged<String> onAmountChanged;

  AppMoneyText? get _equivalent {
    final base = cubit.currencies.where((c) => c.isBase).firstOrNull;
    final fx = cubit.effectiveQuote;
    if (base == null || fx == null || fx.currencyId != currencyId) return null;
    final equivalent = fx.equivalent(controller.text, base.id);
    if (equivalent == null) return null;
    final rounding = MoneyRounding.fromCurrencyRow(
      decimalPlaces: base.decimalPlaces,
      roundingIncrement: base.roundingIncrement,
      roundingMethod: base.roundingMethod,
    );
    return AppMoneyText(
      money: equivalent,
      approximate: true,
      currency: CurrencyDisplay.fromRounding(
        rounding,
        currencyId: base.id,
        label: base.code,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = cubit.fxQuote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppMoneyInput(
          controller: controller,
          amountLabel: CostsKeys.averageCost,
          currencyLabel: CostsKeys.currency,
          currencyId: currencyId,
          baseCurrencyId: cubit.currencies
              .where((c) => c.isBase)
              .firstOrNull
              ?.id,
          currencies: [
            for (final currency in cubit.currencies)
              AppEntityOption<int>(
                value: currency.id,
                label: currency.label,
                code: currency.code,
              ),
          ],
          currencyLoading:
              cubit.currencies.isEmpty && cubit.currenciesFailure == null,
          currencyError: cubit.currenciesFailure?.messageKey.tr(
            context: context,
          ),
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
        if (_equivalent case final equivalent?) equivalent,
        if (cubit.requiresQuote(currencyId))
          AppFxRateField(
            baseLabel:
                cubit.currencies.where((c) => c.isBase).firstOrNull?.code ?? '',
            options: cubit.fxQuote?.options,
            legacyRate: quote != null && quote.options == null
                ? FxRateSelection(
                    FxRateSide.fromCode(quote.side),
                    formatFxRate(quote.quote),
                  )
                : null,
            loadError: cubit.missingApprovedRate
                ? null
                : cubit.fxFailure?.messageKey,
            selection: cubit.rateSelection,
            reason: cubit.rateReason,
            enabled: enabled,
            loading: cubit.fxLoading,
            canManual: sl<AccessCubit>().can(Permissions.fxRates.manual),
            onChanged: (value) {
              cubit.selectRate(value);
              onAmountChanged(controller.text);
            },
            onReasonChanged: (value) {
              cubit.rateReason = value;
              onAmountChanged(controller.text);
            },
            onAddRate:
                sl<AccessCubit>().can(Permissions.fxRates.manual) ||
                    sl<AccessCubit>().can(Permissions.fxRates.manage)
                ? () async {
                    await context.push(ExchangeRatesRoutes.addLocation);
                    if (cubit.isClosed || !context.mounted) return;
                    final request = cubit.loadQuote(currencyId);
                    onAmountChanged(controller.text);
                    await request;
                    if (context.mounted) onAmountChanged(controller.text);
                  }
                : null,
          ),
      ],
    );
  }
}
