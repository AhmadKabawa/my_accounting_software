import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';

/// Presentation maps these typed failures to feature-localized explanations.
class OwnerAlreadyExists extends Failure {
  const OwnerAlreadyExists() : super(messageKey: ErrorKeys.conflict);
}

class OwnerWritePending extends Failure {
  const OwnerWritePending() : super(messageKey: ErrorKeys.timeout);
}
