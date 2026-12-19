import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';

/// Whitelisted settings supported by ADM-06. Unknown database keys are not
/// editable from this screen.
enum SystemSettingKey {
  negativeStockPolicy('NEGATIVE_STOCK_POLICY', 'BLOCK'),
  costMethod('COST_METHOD', 'LAST'),
  requireCostOnSale('REQUIRE_COST_ON_SALE', 'N'),
  discountMaxPercent('DISCOUNT_MAX_PERCENT', '10'),
  timezone('TIMEZONE', 'Asia/Damascus');

  const SystemSettingKey(this.code, this.documentedValue);

  final String code;
  final String documentedValue;

  static SystemSettingKey? fromCode(String code) {
    for (final key in values) {
      if (key.code == code) return key;
    }
    return null;
  }

  /// The only editable choice set currently documented by DATA_MODEL.
  List<String> get allowedValues => switch (this) {
    SystemSettingKey.requireCostOnSale => const ['N', 'Y'],
    _ => const [],
  };

  bool get isDisplayOnly =>
      this == SystemSettingKey.discountMaxPercent ||
      this == SystemSettingKey.negativeStockPolicy ||
      this == SystemSettingKey.costMethod ||
      this == SystemSettingKey.timezone;

  bool get requiresOpeningReadiness =>
      this == SystemSettingKey.requireCostOnSale;

  bool get requiresConfirmation =>
      this == SystemSettingKey.requireCostOnSale;
}

class SystemSettingDraft extends Equatable {
  const SystemSettingDraft({
    required this.scope,
    required this.settingKey,
    required this.value,
    this.branchId,
    this.userId,
  });

  final SystemSettingScope scope;
  final int? branchId;
  final String? userId;
  final SystemSettingKey settingKey;
  final String value;

  bool get hasValidScopeColumns => switch (scope) {
    SystemSettingScope.global => branchId == null && userId == null,
    SystemSettingScope.branch => branchId != null && userId == null,
    SystemSettingScope.user => branchId == null && userId != null,
  };

  bool get hasAllowedValue => settingKey.allowedValues.contains(value);

  @override
  List<Object?> get props => [
    scope,
    branchId,
    userId,
    settingKey,
    value,
  ];
}
