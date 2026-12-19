import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/system_settings/data/models/system_setting_model.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';

abstract interface class SystemSettingsRemoteDataSource {
  Future<ApiResult<List<SystemSettingModel>>> getSettings({
    String? scopeType,
    int? branchId,
    String? userId,
  });

  Future<ApiResult<SystemSettingModel>> saveSetting(
    SystemSettingDraft draft,
  );

  /// Read-only RPC lookup. The response stays opaque until its backend
  /// contract is documented; callers must fail closed when it is unknown.
  Future<ApiResult<Map<String, dynamic>>> getOpeningReadiness();
}
