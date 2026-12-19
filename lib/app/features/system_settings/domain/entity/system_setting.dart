import 'package:equatable/equatable.dart';

enum SystemSettingScope {
  global('GLOBAL'),
  branch('BRANCH'),
  user('USER');

  const SystemSettingScope(this.code);
  final String code;

  static SystemSettingScope fromCode(String code) => switch (code) {
    'GLOBAL' => SystemSettingScope.global,
    'BRANCH' => SystemSettingScope.branch,
    'USER' => SystemSettingScope.user,
    _ => throw FormatException('Unknown settings scope: $code'),
  };
}

/// A persisted settings row. Scope consistency mirrors ck_settings_scope_cols.
class SystemSetting extends Equatable {
  const SystemSetting({
    required this.id,
    required this.scope,
    required this.settingKey,
    required this.value,
    this.branchId,
    this.userId,
    this.updatedBy,
    this.updatedAt,
  });

  final int id;
  final SystemSettingScope scope;
  final int? branchId;
  final String? userId;
  final String settingKey;
  final String value;
  final String? updatedBy;
  final DateTime? updatedAt;

  bool get hasValidScopeColumns => switch (scope) {
    SystemSettingScope.global => branchId == null && userId == null,
    SystemSettingScope.branch => branchId != null && userId == null,
    SystemSettingScope.user => branchId == null && userId != null,
  };

  @override
  List<Object?> get props => [
    id,
    scope,
    branchId,
    userId,
    settingKey,
    value,
    updatedBy,
    updatedAt,
  ];
}
