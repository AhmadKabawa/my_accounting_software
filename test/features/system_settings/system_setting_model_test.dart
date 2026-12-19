import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/system_settings/data/models/system_setting_model.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';

void main() {
  group('SystemSettingModel', () {
    test('parses a global setting with null scope references', () {
      final setting = SystemSettingModel.fromJson({
        'id': 7,
        'scope_type': 'GLOBAL',
        'branch_id': null,
        'user_id': null,
        'setting_key': 'REQUIRE_COST_ON_SALE',
        'value_text': 'N',
        'updated_by': null,
        'updated_at': '2026-12-18T12:00:00Z',
      });

      expect(setting.scope, SystemSettingScope.global);
      expect(setting.hasValidScopeColumns, isTrue);
      expect(setting.value, 'N');
    });

    test('rejects inconsistent scope columns', () {
      expect(
        () => SystemSettingModel.fromJson({
          'id': 7,
          'scope_type': 'GLOBAL',
          'branch_id': 3,
          'user_id': null,
          'setting_key': 'TIMEZONE',
          'value_text': 'Asia/Damascus',
          'updated_by': null,
          'updated_at': null,
        }),
        throwsFormatException,
      );
    });

    test('rejects unknown scope values', () {
      expect(
        () => SystemSettingModel.fromJson({
          'id': 7,
          'scope_type': 'COMPANY',
          'branch_id': null,
          'user_id': null,
          'setting_key': 'TIMEZONE',
          'value_text': 'Asia/Damascus',
          'updated_by': null,
          'updated_at': null,
        }),
        throwsFormatException,
      );
    });
  });

  group('SystemSettingDraft', () {
    test('only exposes the documented N/Y choices for cost-on-sale', () {
      final enabled = SystemSettingDraft(
        scope: SystemSettingScope.global,
        settingKey: SystemSettingKey.requireCostOnSale,
        value: 'Y',
      );
      final unknown = SystemSettingDraft(
        scope: SystemSettingScope.global,
        settingKey: SystemSettingKey.requireCostOnSale,
        value: 'YES',
      );

      expect(enabled.hasAllowedValue, isTrue);
      expect(unknown.hasAllowedValue, isFalse);
    });

    test('keeps unverified setting value domains display-only', () {
      for (final key in [
        SystemSettingKey.negativeStockPolicy,
        SystemSettingKey.costMethod,
        SystemSettingKey.timezone,
      ]) {
        expect(key.isDisplayOnly, isTrue);
        expect(key.allowedValues, isEmpty);
      }
      expect(SystemSettingKey.discountMaxPercent.isDisplayOnly, isTrue);
    });

    test('validates the exact scope columns', () {
      expect(
        SystemSettingDraft(
          scope: SystemSettingScope.branch,
          branchId: 4,
          settingKey: SystemSettingKey.requireCostOnSale,
          value: 'N',
        ).hasValidScopeColumns,
        isTrue,
      );
      expect(
        SystemSettingDraft(
          scope: SystemSettingScope.branch,
          userId: 'user-1',
          settingKey: SystemSettingKey.requireCostOnSale,
          value: 'N',
        ).hasValidScopeColumns,
        isFalse,
      );
    });
  });
}
