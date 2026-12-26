import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

enum AppMoneyDisplayMode { primaryOnly, primaryWithTooltip, both }

class AppMoneySecondary {
  const AppMoneySecondary({
    required this.money,
    required this.currency,
    this.rateSource,
    this.approximate = true,
  });
  final Money money;
  final CurrencyDisplay currency;
  final String? rateSource;
  final bool approximate;
}

/// Displays an already-resolved monetary value. Never converts or changes it.
class AppMoneyText extends StatelessWidget {
  const AppMoneyText({
    super.key,
    required this.money,
    required this.currency,
    this.approximate = false,
    this.rateSource,
    this.secondary,
    this.displayMode = AppMoneyDisplayMode.primaryOnly,
    this.textType = AppTextType.bodyMedium,
  });

  final Money money;
  final CurrencyDisplay currency;
  final bool approximate;
  final String? rateSource;
  final AppMoneySecondary? secondary;
  final AppMoneyDisplayMode displayMode;
  final AppTextType textType;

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
    final text = format(money, currency: currency, approximate: approximate);
    final second = secondary;
    if (second != null &&
        displayMode == AppMoneyDisplayMode.primaryWithTooltip) {
      final secondaryText = format(
        second.money,
        currency: second.currency,
        approximate: second.approximate,
      );
      final source = second.rateSource;
      return Tooltip(
        triggerMode: TooltipTriggerMode.tap,
        message: source == null || source.isEmpty
            ? secondaryText
            : '$secondaryText · $source',
        child: AppText.raw(
          text,
          type: textType,
          style: const TextStyle(
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dotted,
          ),
        ),
      );
    }
    if (second != null && displayMode == AppMoneyDisplayMode.both) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppMoneyText(
            money: money,
            currency: currency,
            approximate: approximate,
            rateSource: rateSource,
            textType: textType,
          ),
          AppMoneyText(
            money: second.money,
            currency: second.currency,
            approximate: second.approximate,
            rateSource: second.rateSource,
          ),
        ],
      );
    }
    final value = AppText.raw(text, type: textType);
    final source = rateSource;
    return source == null || source.isEmpty
        ? value
        : Tooltip(message: source, child: value);
  }
}
