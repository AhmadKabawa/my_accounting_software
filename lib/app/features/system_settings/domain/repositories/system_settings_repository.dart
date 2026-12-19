import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_settings_query.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';

abstract interface class SystemSettingsRepository {
  Future<Either<Failure, List<SystemSetting>>> getSettings(
    SystemSettingsQuery query,
  );

  Future<Either<Failure, SystemSetting>> saveSetting(SystemSettingDraft draft);

  Future<Either<Failure, Map<String, dynamic>>> getOpeningReadiness();
}
