import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';

class ExchangeRateEquation extends StatelessWidget {
  const ExchangeRateEquation({
    super.key,
    required this.rate,
    required this.to,
  });

  final String rate;
  final String to;

  @override
  Widget build(BuildContext context) => AppText.raw(
    '1 USD = ⁨$rate⁩ ⁨$to⁩',
  );
}
