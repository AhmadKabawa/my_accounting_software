import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/money_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'app_money_display_batch.dart';
import 'app_money_text.dart';

/// Server- or owner-resolved display data. The editor never performs FX math.
class AppMoneyQuote {
  const AppMoneyQuote({
    required this.side,
    required this.quoteText,
    required this.equivalent,
    required this.equivalentCurrency,
    this.source,
    this.stale = false,
  });

  final AppKey side;
  final String quoteText;
  final Money equivalent;
  final CurrencyDisplay equivalentCurrency;
  final String? source;
  final bool stale;
}

/// Controlled input: switching currency never touches the numeric controller.
class AppMoneyInput extends StatelessWidget {
  const AppMoneyInput({
    super.key,
    required this.controller,
    required this.amountLabel,
    required this.currencyLabel,
    required this.currencies,
    required this.currencyId,
    required this.baseCurrencyId,
    required this.onCurrencyChanged,
    this.onAmountChanged,
    this.onSubmitted,
    this.density,
    this.validator,
    this.inputFormatters,
    this.quote,
    this.enabled = true,
    this.currencyLoading = false,
    this.currencyError,
  });

  /// Input for a monetary amount whose currency is controlled elsewhere.
  const AppMoneyInput.amount({
    super.key,
    required this.controller,
    required this.amountLabel,
    this.onAmountChanged,
    this.onSubmitted,
    this.density,
    this.validator,
    this.inputFormatters,
    this.enabled = true,
  }) : currencyLabel = null,
       currencies = const [],
       currencyId = null,
       baseCurrencyId = null,
       onCurrencyChanged = null,
       quote = null,
       currencyLoading = false,
       currencyError = null;

  final TextEditingController controller;
  final AppKey amountLabel;
  final AppKey? currencyLabel;
  final List<AppEntityOption<int>> currencies;
  final int? currencyId, baseCurrencyId;
  final ValueChanged<int>? onCurrencyChanged;
  final ValueChanged<String>? onAmountChanged;
  final VoidCallback? onSubmitted;
  final AppDensity? density;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final AppMoneyQuote? quote;
  final bool enabled, currencyLoading;
  final String? currencyError;

  @override
  Widget build(BuildContext context) {
    final amount = AppTextField(
      controller: controller,
      labelKey: amountLabel,
      enabled: enabled,
      validator: validator,
      inputFormatters: inputFormatters,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      density: density,
      onChanged: onAmountChanged,
      onSubmitted: onSubmitted,
    );
    final currencyLabel = this.currencyLabel;
    if (currencyLabel == null) return amount;

    final selected = currencyId;
    final fx = quote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CoreEntityPickerField<int>(
          label: currencyLabel.tr(context: context),
          options: currencies,
          selected: selected == null ? const [] : [selected],
          clearable: false,
          enabled: enabled,
          isLoading: currencyLoading,
          errorText: currencyError,
          onChanged: (values) {
            if (enabled && values.isNotEmpty) {
              onCurrencyChanged?.call(values.first);
            }
          },
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        amount,
        if (selected != null && selected != baseCurrencyId) ...[
          context.ui.spacing.gap(AppSpacing.xs),
          if (fx == null)
            const AppText(MoneyKeys.rateUnavailable)
          else
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                AppText(fx.side),
                if (fx.stale) const AppText(MoneyKeys.stale),
                AppText.raw(fx.quoteText),
                AppMoneyDisplayBatch(
                  amounts: const [],
                  kind: AppMoneyBatchKind.book,
                  child: AppBatchedMoneyText.resolved(
                    money: fx.equivalent,
                    currency: fx.equivalentCurrency,
                    nativeApproximate: true,
                    rateSource: fx.source,
                    displayMode: AppMoneyDisplayMode.primaryOnly,
                  ),
                ),
              ],
            ),
        ],
      ],
    );
  }
}
