import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';

class TransferDraft extends Equatable {
  const TransferDraft({
    required this.fromAccount,
    required this.toAccount,
    required this.sent,
    required this.received,
    required this.date,
    this.partyId,
    this.notes,
  });

  final TransferAccount fromAccount, toAccount;
  final Money sent, received;
  final DateTime date;
  final int? partyId;
  final String? notes;

  bool get sameCurrency => fromAccount.currencyId == toAccount.currencyId;

  static bool _validAmount(Money money, TransferAccount account) {
    final parts = money.toPlainString().split('.');
    return money.isPositive &&
        money.currencyId == account.currencyId &&
        parts.first.length <= 16 &&
        money.amount == money.amount.round(scale: 4) &&
        money.amount == money.amount.round(scale: account.decimalPlaces);
  }

  bool get isValid =>
      fromAccount.id > 0 && toAccount.id > 0 &&
      fromAccount.id != toAccount.id &&
      fromAccount.active && toAccount.active &&
      fromAccount.glAccountId != null && toAccount.glAccountId != null &&
      (partyId == null || partyId! > 0) &&
      _validAmount(sent, fromAccount) &&
      _validAmount(received, toAccount) &&
      (!sameCurrency || sent == received);

  /// Preview only; migration 53 is authoritative for the persisted rate.
  Decimal? get ratePreview {
    if (sameCurrency || !sent.isPositive || !received.isPositive) return null;
    // Exact rational scaling, round half up like positive PostgreSQL numeric.
    final ratio = received.amount / sent.amount;
    final scaled = ratio.numerator * BigInt.from(100000000);
    final rounded = (scaled * BigInt.two + ratio.denominator) ~/
        (ratio.denominator * BigInt.two);
    return Decimal.parse(rounded.toString()) * Decimal.parse('0.00000001');
  }

  @override
  List<Object?> get props =>
      [fromAccount, toAccount, sent, received, date, partyId, notes?.trim()];
}

class TransferPostReceipt {
  const TransferPostReceipt({
    required this.id,
    this.fxDifferenceBase,
    this.journalId,
    this.reconciled = false,
  });

  final int id;
  // Server's base valuation only. Unknown after loss of the posting response.
  final Decimal? fxDifferenceBase;
  final int? journalId;
  final bool reconciled;
}
