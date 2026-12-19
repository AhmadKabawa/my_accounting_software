import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/system_settings/data/datasources/system_settings_remote_data_source.dart';
import 'package:accounting_software/app/features/system_settings/data/models/system_setting_model.dart';
import 'package:accounting_software/app/features/system_settings/data/system_settings_endpoint.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';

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
  Future<ApiResult<SystemSettingModel>> saveSetting(
    SystemSettingDraft draft,
  ) async {
    if (!draft.hasValidScopeColumns || !draft.hasAllowedValue) {
      throw ArgumentError.value(draft, 'draft', 'Invalid settings scope or value');
    }

    final filters = <String, dynamic>{
      'scope_type': 'eq.${draft.scope.code}',
      'setting_key': 'eq.${draft.settingKey.code}',
      'branch_id': draft.branchId == null
          ? 'is.null'
          : 'eq.${draft.branchId}',
      'user_id': draft.userId == null ? 'is.null' : 'eq.${draft.userId}',
      'limit': '1',
    };
    final existing = await _api.get<List<SystemSettingModel>>(
      SystemSettingsEndpoint.collection,
      queryParameters: {
        'select': SystemSettingsEndpoint.select,
        ...filters,
      },
      fromJsonList: (rows) => rows
          .map(
            (row) => SystemSettingModel.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList(growable: false),
    );

    final payload = <String, Object?>{
      'scope_type': draft.scope.code,
      'branch_id': draft.branchId,
      'user_id': draft.userId,
      'setting_key': draft.settingKey.code,
      'value_text': draft.value,
    };
    return switch (existing) {
      ApiFailure<List<SystemSettingModel>>(:final exception) =>
        ApiFailure<SystemSettingModel>(exception),
      ApiSuccess<List<SystemSettingModel>>(:final data) when data.isNotEmpty =>
        _api.patch<SystemSettingModel>(
          SystemSettingsEndpoint.collection,
          queryParameters: {'id': 'eq.${data.first.id}'},
          data: payload,
          options: Options(headers: {'Prefer': 'return=representation'}),
          fromJsonList: (rows) => SystemSettingModel.fromJson(
            Map<String, dynamic>.from(rows.first as Map),
          ),
        ),
      ApiSuccess<List<SystemSettingModel>>() => _api.post<SystemSettingModel>(
        SystemSettingsEndpoint.collection,
        data: payload,
        options: Options(headers: {'Prefer': 'return=representation'}),
        fromJsonList: (rows) => SystemSettingModel.fromJson(
          Map<String, dynamic>.from(rows.first as Map),
        ),
      ),
    };
  }

  @override
  Future<ApiResult<Map<String, dynamic>>> getOpeningReadiness() =>
      _api.post<Map<String, dynamic>>(
        SystemSettingsEndpoint.openingReadiness,
        data: const <String, dynamic>{},
        fromJson: (json) => json,
      );
}
