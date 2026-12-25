import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_badge.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_codes_builder.dart';

class ExchangeRateCard extends StatelessWidget {
  const ExchangeRateCard(this.rate, {super.key});

  final ExchangeRate rate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CurrencyCodesBuilder(
          builder: (_, code) => AppText.raw(
            '1 USD = ${code(rate.toCurrencyId)}',
            weight: FontWeight.w600,
          ),
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        AppFxRateBadge(side: FxRateSide.buy, amount: rate.buyQuote),
        AppFxRateBadge(side: FxRateSide.book, amount: rate.bookQuote),
        AppFxRateBadge(side: FxRateSide.sell, amount: rate.sellQuote),
        context.ui.spacing.gap(AppSpacing.sm),
        AppDateText(value: rate.rateDate, dateOnly: false),
        context.ui.spacing.gap(AppSpacing.sm),
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          children: [
            AppBadge(
              label: _sourceKey(rate.source),
              tone: _sourceTone(rate.source),
            ),
            AppBadge(
              label: rate.isApproved
                  ? ExchangeRatesKeys.approved
                  : ExchangeRatesKeys.pending,
              tone: rate.isApproved
                  ? AppBadgeTone.success
                  : AppBadgeTone.warning,
            ),
          ],
        ),
        if (rate.note != null && rate.note!.isNotEmpty) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          AppText.raw(rate.note!, maxLines: 2),
        ],
      ],
    );
  }

  AppKey _sourceKey(String value) => switch (value) {
    'manual' => ExchangeRatesKeys.manual,
    'system' => ExchangeRatesKeys.system,
    'bank' => ExchangeRatesKeys.bank,
    'market' => ExchangeRatesKeys.market,
    _ => ExchangeRatesKeys.system,
  };

  AppBadgeTone _sourceTone(String value) => switch (value) {
    'manual' => AppBadgeTone.info,
    'system' => AppBadgeTone.neutral,
    'bank' => AppBadgeTone.success,
    'market' => AppBadgeTone.warning,
    _ => AppBadgeTone.neutral,
  };
}
