import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:equatable/equatable.dart';

enum AdjustmentSide { debit, credit }

class AdjustmentCurrency extends Equatable {
  const AdjustmentCurrency(this.id, this.code, this.scale);
  final int id, scale;
  final String code;

  CurrencyDisplay get display =>
      CurrencyDisplay(currencyId: id, decimalPlaces: scale, label: code);

  @override
  List<Object?> get props => [id, code, scale];
}

class AdjustmentOption extends Equatable {
  const AdjustmentOption(this.id, this.label);
  final int id;
  final String label;

  @override
  List<Object?> get props => [id, label];
}

class BalanceAdjustment extends Equatable {
  const BalanceAdjustment({
    required this.id,
    required this.number,
    required this.partyId,
    required this.partyName,
    required this.currency,
    required this.side,
    required this.amount,
    required this.reasonId,
    required this.reason,
    required this.status,
    required this.date,
    this.notes,
    this.reversalOfId,
  });

  final int id, partyId, reasonId;
  final String number, status;
  final String? partyName, reason, notes;
  final AdjustmentCurrency currency;
  final AdjustmentSide side;
  final Money amount;
  final DateTime date;
  final int? reversalOfId;

  bool get draft => status == 'DRAFT';
  bool get posted => status == 'POSTED';
  bool get canReverse => posted && reversalOfId == null;

  @override
  List<Object?> get props => [
    id,
    number,
    partyId,
    partyName,
    currency,
    side,
    amount,
    reasonId,
    reason,
    status,
    date,
    notes,
    reversalOfId,
  ];
}

class AdjustmentDraft extends Equatable {
  const AdjustmentDraft({
    required this.partyId,
    required this.amount,
    required this.side,
    required this.reasonId,
    required this.date,
    this.notes,
  });

  final int partyId, reasonId;
  final Money amount;
  final AdjustmentSide side;
  final DateTime date;
  final String? notes;

  bool get isValid =>
      partyId > 0 &&
      reasonId > 0 &&
      amount.currencyId > 0 &&
      amount.isPositive &&
      amount.amount.scale <= 4;

  Money get delta => side == AdjustmentSide.debit ? amount : -amount;
  Money? after(Money? before) => before == null ? null : before + delta;

  @override
  List<Object?> get props => [partyId, amount, side, reasonId, date, notes];
}
