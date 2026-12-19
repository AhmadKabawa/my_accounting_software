import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

class ApprovedExchangeRate extends Equatable {
  const ApprovedExchangeRate({
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.source,
    required this.rateDate,
  });

  final int fromCurrencyId;
  final int toCurrencyId;
  final Decimal rate;
  final String source;
  final DateTime rateDate;

  @override
  List<Object?> get props => [
    fromCurrencyId,
    toCurrencyId,
    rate,
    source,
    rateDate,
  ];
}
