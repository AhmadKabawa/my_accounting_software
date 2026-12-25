import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

class ExchangeRateCrossPreview extends StatelessWidget {
  const ExchangeRateCrossPreview({
    super.key,
    required this.rates,
    required this.currencies,
  });

  final List<ExchangeRate> rates;
  final CurrencyOptionsState currencies;

  @override
  Widget build(BuildContext context) {
    final canonical = rates.where((rate) =>
      rate.isApproved && currencies.byId(rate.fromCurrencyId)?.isBase == true
    ).toList();
    if (canonical.length < 2) return const SizedBox.shrink();

    final pairs = <Widget>[];
    for (var i = 0; i < canonical.length; i++) {
      for (var j = i + 1; j < canonical.length; j++) {
        final a = canonical[i];
        final b = canonical[j];
        final aCode = currencies.byId(a.toCurrencyId)?.code ?? '${a.toCurrencyId}';
        final bCode = currencies.byId(b.toCurrencyId)?.code ?? '${b.toCurrencyId}';
        final buy = Decimal.parse(b.buyQuote) / Decimal.parse(a.sellQuote);
        final book = Decimal.parse(b.bookQuote) / Decimal.parse(a.bookQuote);
        final sell = Decimal.parse(b.sellQuote) / Decimal.parse(a.buyQuote);
        pairs.add(
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.raw('$aCode / $bCode', weight: FontWeight.w600),
                AppText.raw('${ExchangeRatesKeys.crossBuy.en}: $buy'),
                AppText.raw('${ExchangeRatesKeys.crossBook.en}: $book'),
                AppText.raw('${ExchangeRatesKeys.crossSell.en}: $sell'),
              ],
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(ExchangeRatesKeys.crossRates),
        Wrap(spacing: 8, runSpacing: 8, children: pairs),
      ],
    );
  }
}
