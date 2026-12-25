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
  });

  factory CostFxQuote.fromJson(int currencyId, Map<String, dynamic> json) =>
      CostFxQuote(
        currencyId: currencyId,
        quote: Decimal.parse(json['quote'].toString()),
        bookQuote: Decimal.parse(json['book_quote'].toString()),
        side: json['side'] as String,
        source: json['source'] as String,
        stale: json['is_stale'] == true,
        maxDeviationPercent: Decimal.tryParse(json['max_deviation_percent'].toString()),
      );

  final int currencyId;
  final Decimal quote, bookQuote;
  final String side, source;
  final bool stale;
  final Decimal? maxDeviationPercent;
  final String? manualReason;

  CostFxQuote? manual(String text, String reason) {
    final value = Decimal.tryParse(text.trim());
    final limit = maxDeviationPercent;
    if (value == null || value <= Decimal.zero || quote <= Decimal.zero ||
        limit == null || limit < Decimal.zero ||
        (value - quote).abs() * Decimal.fromInt(100) > quote * limit ||
        reason.trim().isEmpty || reason.trim().length > 500) {
      return null;
    }
    return CostFxQuote(
      currencyId: currencyId, quote: value, bookQuote: value,
      side: 'MANUAL', source: 'MANUAL', stale: stale,
      maxDeviationPercent: limit, manualReason: reason.trim(),
    );
  }

  Money? equivalent(String amount, int baseCurrencyId) {
    if (bookQuote <= Decimal.zero) return null;
    try {
      final value = Decimal.parse(amount);
      return Money((value / bookQuote).toDecimal(scaleOnInfinitePrecision: 18), baseCurrencyId);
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
