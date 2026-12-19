import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/validation/currency_draft_validator.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';

const currencyPreviewSampleAmount = '123.456789';

class CurrencyRoundingPreview extends StatelessWidget {
  const CurrencyRoundingPreview({
    super.key,
    required this.decimalPlacesText,
    required this.roundingIncrementText,
    required this.method,
    required this.symbol,
  });

  final String decimalPlacesText;
  final String roundingIncrementText;
  final MoneyRoundingMethod method;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    if (CurrencyDraftValidator.decimalPlaces(decimalPlacesText) != null ||
        CurrencyDraftValidator.roundingIncrement(roundingIncrementText) !=
            null) {
      return const AppText(CurrenciesKeys.roundingPreviewUnavailable);
    }

    final rounding = MoneyRounding(
      decimalPlaces: int.parse(decimalPlacesText),
      roundingIncrement: Decimal.parse(roundingIncrementText.trim()),
      method: method,
    );
    final rounded = rounding
        .apply(Decimal.parse(currencyPreviewSampleAmount))
        .toString();
    final preview = CurrenciesKeys.roundingPreviewResult.tr(
      context: context,
      namedArgs: {
        'original': '\u2068$currencyPreviewSampleAmount\u2069',
        'rounded': '\u2068$rounded\u2069',
        'symbol': symbol,
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(CurrenciesKeys.preview),
        AppText.raw(preview),
      ],
    );
  }
}
