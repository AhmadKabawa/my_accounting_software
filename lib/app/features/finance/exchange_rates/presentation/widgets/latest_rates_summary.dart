import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_cross_preview.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

class LatestRatesSummary extends StatelessWidget {
  const LatestRatesSummary({super.key});

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LatestRatesCubit, LatestRatesState>(
    builder: (context, state) {
      if (state.loading && state.items.isEmpty) {
        return const LinearProgressIndicator();
      }
      if (state.failure != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(state.failure!.messageKey),
            AppButton(
              CommonKeys.retry,
              onPressed: () => context.read<LatestRatesCubit>().load(),
            ),
          ],
        );
      }
      if (state.items.isEmpty) return AppText(ExchangeRatesKeys.noLatest);
      final currencies = context.watch<CurrencyOptionsCubit>().state;
      final canonical = state.items
          .where((rate) => currencies.byId(rate.fromCurrencyId)?.isBase == true)
          .toList();
      if (canonical.isEmpty) return AppText(ExchangeRatesKeys.noLatest);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ExchangeRatesKeys.latest),
          Wrap(
            spacing: AppSpacing.sm.of(context),
            runSpacing: AppSpacing.sm.of(context),
            children: [
              for (final rate in canonical)
                AppCard(
                  padding: AppSpacing.sm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.raw(
                        '1 USD = ${currencies.byId(rate.toCurrencyId)?.code ?? rate.toCurrencyId}',
                        weight: FontWeight.w600,
                      ),
                      AppFxRateBadge(
                        side: FxRateSide.buy,
                        amount: rate.buyQuote,
                      ),
                      AppFxRateBadge(
                        side: FxRateSide.book,
                        amount: rate.bookQuote,
                      ),
                      AppFxRateBadge(
                        side: FxRateSide.sell,
                        amount: rate.sellQuote,
                      ),
                      AppDateText(value: rate.rateDate, dateOnly: false),
                      const AppBadge(
                        label: ExchangeRatesKeys.approved,
                        tone: AppBadgeTone.success,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: AppSpacing.md.of(context)),
          ExchangeRateCrossPreview(rates: canonical, currencies: currencies),
        ],
      );
    },
  );
}
