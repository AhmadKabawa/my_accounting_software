import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

/// Narrow application contract used by catalog to manage a rule's direct
/// product target without depending on the pricing feature implementation.
abstract interface class PricingRuleTargetActions {
  Future<Either<Failure, bool>> canRemoveProductTarget(
    int ruleId,
    int productId,
  );
  Future<Either<Failure, Unit>> addRuleTarget(
    int ruleId,
    String targetType,
    int targetId,
  );
  Future<Either<Failure, Unit>> removeRuleTarget(
    int ruleId,
    String targetType,
    int targetId,
  );
}
