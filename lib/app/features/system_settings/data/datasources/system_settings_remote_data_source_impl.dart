import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/system_settings/data/datasources/system_settings_remote_data_source.dart';
import 'package:accounting_software/app/features/system_settings/data/models/system_setting_model.dart';
import 'package:accounting_software/app/features/system_settings/data/system_settings_endpoint.dart';

class SystemSettingsRemoteDataSourceImpl
    implements SystemSettingsRemoteDataSource {
  const SystemSettingsRemoteDataSourceImpl(this._api);

  final IApiClient _api;

  @override
  Future<ApiResult<List<SystemSettingModel>>> getSettings({
    String? scopeType,
    int? branchId,
    String? userId,
  }) => _api.get<List<SystemSettingModel>>(
    SystemSettingsEndpoint.collection,
    queryParameters: {
      'select': SystemSettingsEndpoint.select,
      'order': 'scope_type.asc,setting_key.asc,id.asc',
      if (scopeType != null) 'scope_type': 'eq.$scopeType',
      if (branchId != null) 'branch_id': 'eq.$branchId',
      if (userId != null) 'user_id': 'eq.$userId',
    },
    fromJsonList: (rows) => rows
        .map(
          (row) => SystemSettingModel.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false),
  );

  @override
  Future<ApiResult<Map<String, dynamic>>> getOpeningReadiness() =>
      _api.post<Map<String, dynamic>>(
        SystemSettingsEndpoint.openingReadiness,
        data: const <String, dynamic>{},
        fromJson: (json) => json,
      );
}
