import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PricingRuleFailureKeys implements AppKey {
  rulePermissionDenied(
    'لا تملك صلاحية إدارة قواعد التسعير',
    'You do not have permission to manage pricing rules',
  );

  const PricingRuleFailureKeys(this.ar, this.en);
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'pricing.$name';
}

class PricingRuleServerFailure extends Failure {
  PricingRuleServerFailure(this.serverMessage)
    : super(messageKey: _RawServerMessageKey(serverMessage));
  final String serverMessage;
}

class _RawServerMessageKey implements AppKey {
  const _RawServerMessageKey(this.message);
  final String message;

  @override
  String get key => message;
  @override
  String get ar => message;
  @override
  String get en => message;
}
