import 'package:decimal/decimal.dart';
class ApprovedExchangeRate { const ApprovedExchangeRate({required this.fromCurrencyId,required this.toCurrencyId,required this.rate,required this.source,required this.rateDate}); final int fromCurrencyId; final int toCurrencyId; final Decimal rate; final String source; final DateTime rateDate; }
