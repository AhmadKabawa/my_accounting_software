import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/validation/currency_draft_validator.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';

Widget buildCurrencyRoundingPreview({
  required BuildContext context,
  required String decimalPlaces,
  required String roundingIncrement,
  required MoneyRoundingMethod method,
  required int currencyId,
  required String? symbol,
  required String code,
}) {
  if (CurrencyDraftValidator.decimalPlaces(decimalPlaces) != null ||
      CurrencyDraftValidator.roundingIncrement(roundingIncrement) != null) {
    return AppText(CurrenciesKeys.roundingPreviewUnavailable);
  }
  try {
    final places = int.parse(decimalPlaces);
    final increment = Decimal.parse(roundingIncrement);
    final rounding = MoneyRounding(
      decimalPlaces: places,
      roundingIncrement: increment,
      method: method,
    );
    final rounded = Money.parse(
      '123.456789',
      currencyId,
    ).rounded(rounding).toPlainString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(CurrenciesKeys.preview),
        AppText.raw(
          '${CurrenciesKeys.previewAmount.tr(context: context)} → '
          '\u2068123.456789\u2069 → '
          '\u2068$rounded\u2069 ${symbol ?? code.toUpperCase()}',
        ),
      ],
    );
  } catch (_) {
    return AppText(CurrenciesKeys.roundingPreviewUnavailable);
  }
}
