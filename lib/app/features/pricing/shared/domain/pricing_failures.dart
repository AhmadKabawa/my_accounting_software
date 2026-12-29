import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failure_keys.dart';

class PricingDuplicateFailure extends Failure {
  const PricingDuplicateFailure() : super(messageKey: PricingFailureKeys.duplicate);
}

class PricingReferenceFailure extends Failure {
  const PricingReferenceFailure([this.field = 'scope'])
    : super(messageKey: PricingFailureKeys.reference);
  final String field;
}

class PricingRuleConflictFailure extends Failure {
  const PricingRuleConflictFailure()
    : super(messageKey: PricingFailureKeys.conflictWarning);
}
