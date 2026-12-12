import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';

class CurrencyStatusBadge extends StatelessWidget {
  const CurrencyStatusBadge(this.currency, {super.key});

  final Currency currency;

  @override
  Widget build(BuildContext context) => AppBadge(
    label: currency.isActive ? CurrenciesKeys.active : CurrenciesKeys.inactive,
    tone: currency.isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
    size: AppBadgeSize.small,
  );
}
