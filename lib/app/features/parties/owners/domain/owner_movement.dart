import 'package:accounting_software/app/core/foundation/money/money.dart';

enum OwnerMovementKind {
  withdrawal('OWNER_WITHDRAWAL'), contribution('OWNER_CONTRIBUTION');
  const OwnerMovementKind(this.code);
  final String code;
}

class OwnerMovementLine {
  const OwnerMovementLine(this.money, this.account, this.currency, this.places);
  final Money money;
  final String? account, currency;
  final int? places;
}

class OwnerMovement {
  const OwnerMovement({required this.id, required this.branchId, required this.date, required this.kind,
    required this.status, required this.lines, this.reason});
  final int id, branchId;
  final DateTime date;
  final OwnerMovementKind kind;
  final String status;
  final String? reason;
  final List<OwnerMovementLine> lines;
}
