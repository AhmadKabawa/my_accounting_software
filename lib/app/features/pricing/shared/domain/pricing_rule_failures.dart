import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PricingRuleServerFailure extends Failure {
  const PricingRuleServerFailure(this.serverMessage)
      : super(messageKey: _RawServerMessageKey(serverMessage));
  final String serverMessage;
}

class _RawServerMessageKey implements AppKey {
  const _RawServerMessageKey(this.message);
  final String message;

  @override String get key => message;
  @override String get ar => message;
  @override String get en => message;
}
