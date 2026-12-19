import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'currency_status_badge.dart';

class CurrencyCard extends StatelessWidget {
  const CurrencyCard(this.currency, {super.key});

  final Currency currency;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText.raw(currency.code),
      context.ui.spacing.gap(AppSpacing.xs),
      AppText.raw(currency.name),
      context.ui.spacing.gap(AppSpacing.sm),
      AppText.raw(
        currency.countryName ?? CommonKeys.noValue.tr(context: context),
      ),
      context.ui.spacing.gap(AppSpacing.sm),
      Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.sm,
        children: [
          if (currency.isBase)
            const AppBadge(label: CurrenciesKeys.base, tone: AppBadgeTone.info),
          CurrencyStatusBadge(currency),
        ],
      ),
    ],
  );
}
