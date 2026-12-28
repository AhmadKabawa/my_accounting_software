import 'package:equatable/equatable.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';

enum OwnerPaymentMethod {
  bankTransfer('BANK_TRANSFER'), cheque('CHEQUE');
  const OwnerPaymentMethod(this.code);
  final String code;
}

class OwnerPaymentReason extends Equatable {
  const OwnerPaymentReason(this.id, this.name, this.kind, this.glAccountId);
  final int id, glAccountId;
  final String name;
  final OwnerMovementKind kind;
  @override
  List<Object?> get props => [id, name, kind, glAccountId];
}

class OwnerBankAccount extends Equatable {
  const OwnerBankAccount(this.id, this.name, this.currencyId, this.currency, this.places,
    this.branchId, this.glAccountId);
  final int id, currencyId, places, glAccountId;
  final int? branchId;
  final String name, currency;
  @override
  List<Object?> get props => [id, name, currencyId, currency, places, branchId, glAccountId];
}

class OwnerPaymentDraft extends Equatable {
  const OwnerPaymentDraft({required this.ownerId, required this.partyId, required this.branchId,
    required this.kind, required this.date, required this.reason, required this.account,
    required this.amount, required this.method, this.reference, this.notes});
  final int ownerId, partyId, branchId;
  final OwnerMovementKind kind;
  final DateTime date;
  final OwnerPaymentReason reason;
  final OwnerBankAccount account;
  final Money amount;
  final OwnerPaymentMethod method;
  final String? reference, notes;

  String get direction => kind == OwnerMovementKind.withdrawal ? 'OUT' : 'IN';
  bool get isValid => ownerId > 0 && partyId > 0 && branchId > 0 &&
    reason.id > 0 && reason.glAccountId > 0 && reason.kind == kind &&
    account.id > 0 && account.glAccountId > 0 &&
    (account.branchId == null || account.branchId == branchId) &&
    amount.currencyId == account.currencyId && amount.isPositive &&
    amount.amount == amount.amount.round(scale: 4) &&
    amount.amount == amount.amount.round(scale: account.places) &&
    amount.amount < Decimal.parse('10000000000000000') &&
    (reference?.trim().length ?? 0) <= 100;

  @override
  List<Object?> get props => [
    ownerId, partyId, branchId, kind, date, reason, account, amount, method, reference, notes,
  ];
}
