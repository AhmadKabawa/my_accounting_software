import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';

class ExchangeRateEquation extends StatelessWidget {
  const ExchangeRateEquation({
    super.key,
    required this.from,
    required this.rate,
    required this.to,
  });

  final String from;
  final String rate;
  final String to;

  @override
  Widget build(BuildContext context) => AppText.raw(
    ExchangeRatesKeys.equation.tr(
      context: context,
      namedArgs: {
        'from': '\u2068$from\u2069',
        'rate': '\u2068$rate\u2069',
        'to': '\u2068$to\u2069',
      },
    ),
  );
}
