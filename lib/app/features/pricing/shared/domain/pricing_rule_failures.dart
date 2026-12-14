import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PricingRuleServerFailure extends Failure {
  const PricingRuleServerFailure(this.serverMessage)
      : super(messageKey: PricingKeys.ruleServerError);
  final String serverMessage;
}
