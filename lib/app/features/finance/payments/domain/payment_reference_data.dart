import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class FinancialAccountOption {
  const FinancialAccountOption({
    required this.id,
    required this.name,
    required this.type,
    required this.currencyId,
    required this.isActive,
    this.branchId,
    this.glAccountId,
  });
  final int id;
  final String name;
  final String type;
  final int currencyId;
  final bool isActive;
  final int? branchId;
  final int? glAccountId;
}

class PartyBalance {
  const PartyBalance({
    required this.partyId,
    required this.partyName,
    required this.partyType,
    required this.currencyId,
    required this.currencyCode,
    required this.totalDebit,
    required this.totalCredit,
    required this.balance,
    this.lastEntryDate,
  });
  final int partyId;
  final String partyName;
  final String partyType;
  final int currencyId;
  final String currencyCode;
  final Money totalDebit;
  final Money totalCredit;
  final Money balance;
  final DateTime? lastEntryDate;
}

class PaymentExchangeRate {
  const PaymentExchangeRate({
    required this.fromCurrencyId,
    required this.toCurrencyId,
    required this.rate,
    required this.source,
    required this.rateDate,
    this.rateId,
    this.isStale = false,
    this.maxAgeHours,
    this.maxDeviationPercent,
  });
  final int fromCurrencyId;
  final int toCurrencyId;
  final Decimal rate;
  final String source;
  final DateTime rateDate;
  final int? rateId;
  final bool isStale;
  final Decimal? maxAgeHours;
  final Decimal? maxDeviationPercent;
}
