import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/system_settings/data/datasources/system_settings_remote_data_source.dart';
import 'package:accounting_software/app/features/system_settings/data/models/system_setting_model.dart';
import 'package:accounting_software/app/features/system_settings/data/repositories/system_settings_repository_impl.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';
import 'package:accounting_software/app/features/system_settings/domain/failures/system_settings_failures.dart';

void main() {
  test(
    'does not write REQUIRE_COST_ON_SALE=Y without verified readiness',
    () async {
      final remote = _FakeSettingsRemoteDataSource();
      final repository = SystemSettingsRepositoryImpl(remote);
      final readiness = await repository.getOpeningReadiness();
      expect(readiness.isRight(), isTrue);

      final result = await repository.saveSetting(
        const SystemSettingDraft(
          scope: SystemSettingScope.global,
          settingKey: SystemSettingKey.requireCostOnSale,
          value: 'Y',
        ),
      );

      expect(result.isLeft(), isTrue);
      expect(
        result.swap().getOrElse(() => throw StateError('missing failure')),
        isA<SystemSettingReadinessUnverifiedFailure>(),
      );
      expect(remote.saveCalls, 0);
    },
  );

  test('allows the documented safe N value through the repository', () async {
    final remote = _FakeSettingsRemoteDataSource();
    final repository = SystemSettingsRepositoryImpl(remote);

    final result = await repository.saveSetting(
      const SystemSettingDraft(
        scope: SystemSettingScope.global,
        settingKey: SystemSettingKey.requireCostOnSale,
        value: 'N',
      ),
    );

    expect(result.isRight(), isTrue);
    expect(remote.saveCalls, 1);
  });

  test('rejects display-only and undocumented setting values', () async {
    final remote = _FakeSettingsRemoteDataSource();
    final repository = SystemSettingsRepositoryImpl(remote);

    final displayOnly = await repository.saveSetting(
      const SystemSettingDraft(
        scope: SystemSettingScope.global,
        settingKey: SystemSettingKey.discountMaxPercent,
        value: '12',
      ),
    );
    final unsupported = await repository.saveSetting(
      const SystemSettingDraft(
        scope: SystemSettingScope.global,
        settingKey: SystemSettingKey.requireCostOnSale,
        value: 'YES',
      ),
    );

    expect(displayOnly.isLeft(), isTrue);
    expect(unsupported.isLeft(), isTrue);
    expect(remote.saveCalls, 0);
  });
}

class _FakeSettingsRemoteDataSource implements SystemSettingsRemoteDataSource {
  int saveCalls = 0;

  @override
  Future<ApiResult<List<SystemSettingModel>>> getSettings({
    String? scopeType,
    int? branchId,
    String? userId,
  }) async => const ApiSuccess([]);

  @override
  Future<ApiResult<Map<String, dynamic>>> getOpeningReadiness() async =>
      const ApiSuccess({
        'require_cost_on_sale': 'N',
        'variants_total': 1,
        'variants_without_cost': 0,
        'variants_with_stock_without_cost': 0,
        'financial_accounts_without_opening': 0,
        'opening_stock_movements': 1,
      });

  @override
  Future<ApiResult<SystemSettingModel>> saveSetting(
    SystemSettingDraft draft,
  ) async {
    saveCalls++;
    return ApiSuccess(
      SystemSettingModel(
        id: 1,
        scope: draft.scope,
        branchId: draft.branchId,
        userId: draft.userId,
        settingKey: draft.settingKey.code,
        value: draft.value,
      ),
    );
  }
}
