import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

/// Server-resolved purchase FX quote at the invoice's local end-of-day.
class ApprovedExchangeRate extends Equatable {
  const ApprovedExchangeRate({
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.source,
    this.rateId,
    this.rateDate,
    this.isStale = false,
    this.maxAgeHours,
    this.maxDeviationPercent,
  });

  final int fromCurrencyId;
  final int toCurrencyId;
  final Decimal rate;
  final String source;
  final int? rateId;
  final DateTime? rateDate;
  final bool isStale;
  final Decimal? maxAgeHours;
  final Decimal? maxDeviationPercent;

  @override
  List<Object?> get props => [
    fromCurrencyId,
    toCurrencyId,
    rate,
    source,
    rateId,
    rateDate,
    isStale,
    maxAgeHours,
    maxDeviationPercent,
  ];
}
