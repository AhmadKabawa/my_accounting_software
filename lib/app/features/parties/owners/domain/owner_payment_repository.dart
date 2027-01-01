import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';

class OwnerPaymentPending extends Failure {
  const OwnerPaymentPending({required AppKey message, this.id}) : super(messageKey: message);
  final int? id;
  @override
  List<Object?> get props => [...super.props, id];
}

abstract interface class OwnerPaymentRepository {
  Future<Either<Failure, PaginatedResult<OwnerPaymentReason>>> reasons(OwnerMovementKind kind, String search, int page);
  Future<Either<Failure, PaginatedResult<OwnerBankAccount>>> accounts(int branchId, String search, int page);
  Future<Either<Failure, int>> createAndPost(OwnerPaymentDraft draft, {required bool Function() canContinue});
  Future<Either<Failure, Unit>> reverse(int paymentId, String reason, {required bool Function() canContinue});
}

abstract interface class OwnerPaymentRecovery {
  Future<Either<Failure, OwnerPaymentDraft?>> pendingPayment(int owner, int branch, OwnerMovementKind kind);
}
