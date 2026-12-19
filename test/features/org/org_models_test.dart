import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/org/data/org_remote.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';

void main() {
  test('organization localization keys are distinct, including name', () {
    final keys = OrgKeys.values.map((value) => value.key).toSet();
    expect(keys.length, OrgKeys.values.length);
    expect(OrgKeys.name.key, 'org.name');
    expect(OrgKeys.showWarehouses.key, 'org.showWarehouses');
  });

  test('RETURNS and DAMAGED are always sent non-sellable', () {
    for (final type in [WarehouseType.returns, WarehouseType.damaged]) {
      final draft = WarehouseDraft(
        code: 'X', name: 'X', branchId: 1,
        type: type, isSellable: true, isOnlineFulfillment: false,
      );
      expect(OrgRemote.warehouseJson(draft)['is_sellable'], false);
    }
  });

  test('central warehouse has no branch', () {
    const draft = WarehouseDraft(
      code: 'C', name: 'Central', branchId: 2,
      type: WarehouseType.central, isSellable: true,
      isOnlineFulfillment: false,
    );
    expect(draft.isValid, false);
  });

  test('branch code cannot be included in an edit payload', () {
    const draft = BranchDraft(code: 'B1', name: 'Updated branch');
    expect(OrgRemote.branchJson(draft)['code'], 'B1');
    expect(OrgRemote.branchJson(draft, includeCode: false),
        isNot(contains('code')));
  });

  test('required fields and schema length are validated', () {
    expect(const BranchDraft(code: '', name: 'B').isValid, false);
    expect(BranchDraft(code: List.filled(51, 'a').join(), name: 'B').isValid,
        false);
    expect(const BranchDraft(code: 'B1', name: ' Branch ').isValid, true);
  });

  test('unknown warehouse types cannot silently become GENERAL', () {
    expect(() => WarehouseType.parse('UNKNOWN'), throwsStateError);
  });
}
