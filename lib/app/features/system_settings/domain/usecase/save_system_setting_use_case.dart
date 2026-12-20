import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';
import 'package:accounting_software/app/features/system_settings/domain/repositories/system_settings_repository.dart';

class SaveSystemSettingUseCase
    extends UseCase<SystemSetting, SystemSettingDraft> {
  SaveSystemSettingUseCase(this._repository);

  final SystemSettingsRepository _repository;

  @override
  Future<Either<Failure, SystemSetting>> call(SystemSettingDraft params) =>
      _repository.saveSetting(params);
}
