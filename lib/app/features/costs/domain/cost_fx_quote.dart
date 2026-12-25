import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class CostFxQuote {
  const CostFxQuote({
    required this.currencyId,
    required this.quote,
    required this.bookQuote,
    required this.side,
    required this.source,
    required this.stale,
    this.maxDeviationPercent,
    this.manualReason,
    this.options,
  });

  factory CostFxQuote.fromJson(int currencyId, Map<String, dynamic> json) =>
      CostFxQuote(
        currencyId: currencyId,
        quote: Decimal.parse(json['quote'].toString()),
        bookQuote: Decimal.parse(json['book_quote'].toString()),
        side: json['side'] as String,
        source: json['source'] as String,
        stale: json['is_stale'] == true,
        maxDeviationPercent: Decimal.tryParse(
          json['max_deviation_percent'].toString(),
        ),
        options: FxRateOptions.tryFromJson(json),
      );

  final int currencyId;
  final Decimal quote;
  final Decimal? bookQuote;
  final String side, source;
  final bool stale;
  final Decimal? maxDeviationPercent;
  final String? manualReason;

  final FxRateOptions? options;

  CostFxQuote? selected(FxRateSelection selection, String reason) {
    final rates = options;
    if (rates == null || !rates.accepts(selection, canManual: true))
      return null;
    final manual = selection.side == FxRateSide.manual;
    return CostFxQuote(
      currencyId: currencyId,
      quote: selection.amount!,
      bookQuote: bookQuote,
      side: selection.side.code,
      source: manual ? 'MANUAL' : source,
      stale: stale,
      maxDeviationPercent: maxDeviationPercent,
      manualReason: manual && reason.trim().isNotEmpty ? reason.trim() : null,
      options: options,
    );
  }

  static CostFxQuote? withoutReference(
    int currencyId,
    FxRateSelection selection,
    String reason,
  ) => selection.isValidManual
      ? CostFxQuote(
          currencyId: currencyId,
          quote: selection.amount!,
          bookQuote: null,
          side: FxRateSide.manual.code,
          source: FxRateSide.manual.code,
          stale: false,
          manualReason: reason.trim().isEmpty ? null : reason.trim(),
        )
      : null;

  Money? equivalent(String amount, int baseCurrencyId) {
    if (quote <= Decimal.zero) return null;
    try {
      final value = Decimal.parse(amount);
      return Money(
        (value / quote).toDecimal(scaleOnInfinitePrecision: 18),
        baseCurrencyId,
      );
    } on FormatException {
      return null;
    }
  }
}

abstract interface class CostFxRepository {
  Future<Either<Failure, CostFxQuote>> load(int currencyId);
  Future<Either<Failure, Unit>> save({
    required int id,
    required bool model,
    required String cost,
    required String reason,
    required CostFxQuote quote,
  });
}
