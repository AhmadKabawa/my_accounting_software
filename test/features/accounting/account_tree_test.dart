import 'package:accounting_software/app/features/accounting/domain/account_tree.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_models.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

GlAccount account(int id, {int? parent, bool postable = false, bool active = true}) =>
    GlAccount(id: id, parentId: parent, code: 'A$id', name: 'Account $id',
      type: AccountType.asset, normalBalance: NormalBalance.debit,
      postable: postable, system: false, active: active);

void main() {
  test('orphans, nested descendants, and sibling order are stable', () {
    final tree = AccountTree([
      account(3, parent: 2), account(2, parent: 1), account(1),
      account(4, parent: 100), account(5, parent: 1),
    ]);
    expect(tree.roots(AccountOrder.code).map((a) => a.id), [1, 4]);
    expect(tree.children(1).map((a) => a.id), [2, 5]);
    expect(tree.descendants(1), {2, 3, 5});
    expect(tree.parentOptions(1).map((a) => a.id), [4]);
    expect(tree.parentPath(tree.byId[3]!), ['Account 1', 'Account 2']);
    expect(tree.visibleRows(tree.roots(AccountOrder.code), AccountOrder.code, {1, 2}).map((row) => (row.$1.id, row.$2)), [(1, 0), (2, 1), (3, 2), (5, 1), (4, 0)]);
  });

  test('cycle is not hidden and traversal terminates', () {
    final tree = AccountTree([account(1, parent: 2), account(2, parent: 1)]);
    expect(tree.roots(AccountOrder.code).map((a) => a.id), [1]);
    expect(tree.descendants(1), {2});
    expect(tree.parentOptions(1), isEmpty);
  });

  test('deactivation refuses visible movement, missing evidence, children and mappings', () {
    final root = account(1);
    final leaf = account(2, parent: 1, postable: true);
    final tree = AccountTree([root, leaf]);
    AccountingSnapshot snapshot({List<AccountMapping> mappings = const [], Map<int, AccountBalance> balances = const {}}) =>
        AccountingSnapshot(accounts: [root, leaf], mappings: mappings, balances: balances, baseCurrency: null);
    expect(tree.deactivateProblem(root, snapshot(), completeMovementScope: true), AccountProblem.activeChildren);
    expect(tree.deactivateProblem(leaf, snapshot(), completeMovementScope: true), AccountProblem.unknownMovement);
    expect(tree.deactivateProblem(leaf, snapshot(mappings: const [AccountMapping('AR_CUSTOMERS', null, 2)]), completeMovementScope: true), AccountProblem.mapped);
    expect(tree.deactivateProblem(leaf, snapshot(balances: {
      2: AccountBalance(2, Decimal.one, Decimal.one, Decimal.zero),
    }), completeMovementScope: true), AccountProblem.movement);
    expect(tree.deactivateProblem(leaf, snapshot(balances: {
      2: AccountBalance(2, Decimal.zero, Decimal.zero, Decimal.zero),
    }), completeMovementScope: false), AccountProblem.unknownMovement);
  });

  test('all mapping keys are known and additional keys are retained', () {
    final snapshot = AccountingSnapshot(accounts: [], mappings: [
      const AccountMapping('NEW_EVENT', null, 1),
    ], balances: {}, baseCurrency: null);
    expect(knownMappingKeys, hasLength(24));
    expect(snapshot.mappingKeys, hasLength(25));
    expect(snapshot.missingKeys, hasLength(24));
    expect(snapshot.globalMapping('NEW_EVENT')?.accountId, 1);
  });
}
