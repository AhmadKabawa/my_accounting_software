import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/system_settings/data/datasources/system_settings_remote_data_source.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_settings_query.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';
import 'package:accounting_software/app/features/system_settings/domain/failures/system_settings_failures.dart';
import 'package:accounting_software/app/features/system_settings/domain/repositories/system_settings_repository.dart';

class SystemSettingsRepositoryImpl implements SystemSettingsRepository {
  const SystemSettingsRepositoryImpl(this._remote);

  final SystemSettingsRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<SystemSetting>>> getSettings(
    SystemSettingsQuery query,
  ) async {
    final result = await _remote.getSettings(
      scopeType: query.scopeType,
      branchId: query.branchId,
      userId: query.userId,
    );
    return result.when(
      success: (rows) => Right<Failure, List<SystemSetting>>(rows),
      failure: (exception) => Left(ExceptionMapper.map(exception)),
    );
  }

  @override
  Future<Either<Failure, SystemSetting>> saveSetting(
    SystemSettingDraft draft,
  ) async {
    if (!draft.hasValidScopeColumns ||
        !draft.hasAllowedValue ||
        draft.settingKey.isDisplayOnly) {
      return const Left(SystemSettingDraftInvalidFailure());
    }
    if (draft.settingKey.requiresOpeningReadiness && draft.value == 'Y') {
      // The RPC exists, but its JSON contract is not documented. Do not
      // interpret an unknown response as complete and never enable this write.
      return const Left(SystemSettingReadinessUnverifiedFailure());
    }
    final result = await _remote.saveSetting(draft);
    return result.when(
      success: (setting) => Right<Failure, SystemSetting>(setting),
      failure: (exception) => Left(ExceptionMapper.map(exception)),
    );
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getOpeningReadiness() async {
    final result = await _remote.getOpeningReadiness();
    return result.when(
      success: (data) => Right<Failure, Map<String, dynamic>>(data),
      failure: (exception) => Left(ExceptionMapper.map(exception)),
    );
  }
}
