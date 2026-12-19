import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';

class SystemSettingDraftInvalidFailure extends Failure {
  const SystemSettingDraftInvalidFailure()
    : super(messageKey: ErrorKeys.validation);
}

class SystemSettingReadinessUnverifiedFailure extends Failure {
  const SystemSettingReadinessUnverifiedFailure()
    : super(messageKey: SystemSettingsKeys.readinessUnverified);
}
