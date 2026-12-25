import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

class ExchangeRateEquation extends StatelessWidget {
  const ExchangeRateEquation({super.key, required this.rate, required this.to});

  final String rate;
  final String to;

  @override
  Widget build(BuildContext context) =>
      AppText.raw('1 USD = \u2068${formatFxRate(rate)}\u2069 \u2068$to\u2069');
}
