import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Displays an already-resolved monetary value. Never converts or changes it.
class AppMoneyText extends StatelessWidget {
  const AppMoneyText({
    super.key,
    required this.money,
    required this.currency,
    this.approximate = false,
    this.rateSource,
  });

  final Money money;
  final CurrencyDisplay currency;
  final bool approximate;
  final String? rateSource;

  static String format(
    Money money, {
    required CurrencyDisplay currency,
    bool approximate = false,
  }) {
    final text = AmountFormatter.format(money, currency: currency);
    return approximate ? '≈ $text' : text;
  }

  @override
  Widget build(BuildContext context) {
    final value = AppText.raw(
      format(money, currency: currency, approximate: approximate),
    );
    final source = rateSource;
    return source == null || source.isEmpty
        ? value
        : Tooltip(message: source, child: value);
  }
}
