import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_calculator.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceRulePreview extends StatelessWidget {
  const PriceRulePreview({
    super.key,
    required this.method,
    required this.percentage,
    this.roundingIncrement,
    this.decimalPlaces,
  });

  final String method;
  final String percentage;
  final double? roundingIncrement;
  final int? decimalPlaces;

  @override
  Widget build(BuildContext context) {
    final value = PriceRuleCalculator.calculate(
      cost: 100,
      percentage: double.tryParse(percentage) ?? 0,
      method: method,
      roundingIncrement: roundingIncrement,
      decimalPlaces: decimalPlaces,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(PricingKeys.example),
        const AppText(PricingKeys.exampleInput),
        AppText.raw(
          PricingKeys.liveResult.tr(
            context: context,
            namedArgs: {
              'value': value?.toString() ??
                  PricingKeys.notAvailable.tr(context: context),
            },
          ),
        ),
      ],
    );
  }
}
