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
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

class LatestRatesSummary extends StatelessWidget {
  const LatestRatesSummary({super.key});
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LatestRatesCubit, LatestRatesState>(
    builder: (context, state) {
      if (state.loading && state.items.isEmpty)
        return const LinearProgressIndicator();
      if (state.failure != null)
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
      if (state.items.isEmpty) return AppText(ExchangeRatesKeys.noLatest);
      final currencies = context.watch<CurrencyOptionsCubit>().state;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ExchangeRatesKeys.latest),
          Wrap(
            spacing: AppSpacing.sm.of(context),
            runSpacing: AppSpacing.sm.of(context),
            children: [
              for (final r in state.items)
                AppCard(
                  padding: AppSpacing.sm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.raw(
                        '1 ${currencies.byId(r.fromCurrencyId)?.code ?? r.fromCurrencyId} = ${r.rate} ${currencies.byId(r.toCurrencyId)?.code ?? r.toCurrencyId}',
                        weight: FontWeight.w600,
                      ),
                      AppDateText(value: r.rateDate, dateOnly: true),
                      const AppBadge(
                        label: ExchangeRatesKeys.approved,
                        tone: AppBadgeTone.success,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );
}
