import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PricingDuplicateFailure extends Failure {
  const PricingDuplicateFailure() : super(messageKey: PricingKeys.duplicate);
}
class PricingReferenceFailure extends Failure {
  const PricingReferenceFailure([this.field = 'scope']) : super(messageKey: PricingKeys.reference);
  final String field;
}
class PricingCurrencyInUseFailure extends Failure {
  const PricingCurrencyInUseFailure() : super(messageKey: PricingKeys.currencyInUse);
}

class PricingRuleConflictFailure extends Failure {
  const PricingRuleConflictFailure() : super(messageKey: PricingKeys.conflictWarning);
}
