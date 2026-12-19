import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';

class SystemSettingModel extends SystemSetting {
  const SystemSettingModel({
    required super.id,
    required super.scope,
    required super.settingKey,
    required super.value,
    super.branchId,
    super.userId,
    super.updatedBy,
    super.updatedAt,
  });

  factory SystemSettingModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final scope = json['scope_type'];
    final branchId = json['branch_id'];
    final userId = json['user_id'];
    final key = json['setting_key'];
    final value = json['value_text'];
    final updatedBy = json['updated_by'];
    final updatedAt = json['updated_at'];

    if (id is! int ||
        scope is! String ||
        key is! String ||
        key.isEmpty ||
        value is! String ||
        (branchId != null && branchId is! int) ||
        (userId != null && userId is! String) ||
        (updatedBy != null && updatedBy is! String) ||
        (updatedAt != null && updatedAt is! String)) {
      throw const FormatException('Invalid system setting row');
    }

    final result = SystemSettingModel(
      id: id,
      scope: SystemSettingScope.fromCode(scope),
      branchId: branchId as int?,
      userId: userId as String?,
      settingKey: key,
      value: value,
      updatedBy: updatedBy as String?,
      updatedAt: updatedAt == null ? null : DateTime.tryParse(updatedAt),
    );
    if (!result.hasValidScopeColumns) {
      throw const FormatException('Invalid system setting scope columns');
    }
    return result;
  }
}
