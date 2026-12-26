import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';

AccessSnapshot _snapshot({
  Set<Permission> permissions = const {
    Permission('purchasing.view'),
    Permission('purchasing.create'),
  },
}) => AccessSnapshot(
  userId: 'user',
  username: 'buyer',
  email: null,
  isSuperAdmin: false,
  roles: const [],
  permissions: permissions,
  branches: const [
    AccessBranch(id: 1, code: 'A', name: 'A', canView: true, canOperate: true),
    AccessBranch(id: 2, code: 'B', name: 'B', canView: true, canOperate: false),
  ],
  warehouses: const [
    AccessWarehouse(
      id: 1,
      code: 'G',
      name: 'General',
      type: 'GENERAL',
      branchId: 1,
      isSellable: false,
    ),
    AccessWarehouse(
      id: 2,
      code: 'D',
      name: 'Damaged',
      type: 'DAMAGED',
      branchId: 1,
      isSellable: false,
    ),
    AccessWarehouse(
      id: 3,
      code: 'R',
      name: 'Returns',
      type: 'RETURNS',
      branchId: 1,
      isSellable: false,
    ),
    AccessWarehouse(
      id: 4,
      code: 'C',
      name: 'Central',
      type: 'CENTRAL',
      branchId: null,
      isSellable: false,
    ),
  ],
  posTerminals: const [],
);

void main() {
  test("payment requires an operating branch and an explicit grant", () {
    const pay = PurchaseInvoiceAccess.paymentsPermission;
    final access = _snapshot(
      permissions: const {pay, Permission("purchasing.view")},
    );
    expect(PurchaseInvoiceAccess.canOperate(null, 1, pay), isFalse);
    expect(PurchaseInvoiceAccess.canOperate(access, 1, pay), isTrue);
    expect(PurchaseInvoiceAccess.canOperate(access, 2, pay), isFalse);
  });
  for (final code in [
    'purchasing.view',
    'purchasing.create',
    'purchasing.post',
    'accounting.view',
    'reports.view',
    'finance.view',
  ]) {
    test('$code alone can read an allowed invoice branch', () {
      final access = _snapshot(permissions: {Permission(code)});
      expect(PurchaseInvoiceAccess.canView(access, 1), isTrue);
      expect(PurchaseInvoiceAccess.canView(access, 99), isFalse);
      if (code != 'purchasing.create') {
        expect(
          PurchaseInvoiceAccess.canOperate(
            access,
            1,
            PurchaseInvoiceAccess.createPermission,
          ),
          isFalse,
        );
      }
    });
  }

  test('unrelated permission does not grant invoice read', () {
    final access = _snapshot(permissions: {const Permission('costs.view')});
    expect(PurchaseInvoiceAccess.canView(access, 1), isFalse);
  });

  test('access failure denies everything', () {
    expect(PurchaseInvoiceAccess.canView(null, 1), isFalse);
    expect(PurchaseInvoiceAccess.receivingWarehouseIds(null), isEmpty);
  });

  test('cannot create in a read-only branch or post without permission', () {
    final access = _snapshot();
    expect(
      PurchaseInvoiceAccess.canOperate(
        access,
        1,
        PurchaseInvoiceAccess.createPermission,
      ),
      isTrue,
    );
    expect(PurchaseInvoiceAccess.canView(access, 2), isTrue);
    expect(
      PurchaseInvoiceAccess.canOperate(
        access,
        2,
        PurchaseInvoiceAccess.createPermission,
      ),
      isFalse,
    );
    expect(
      PurchaseInvoiceAccess.canOperate(
        access,
        1,
        PurchaseInvoiceAccess.postPermission,
      ),
      isFalse,
    );
  });

  test('damaged and returns remain excluded even with central access', () {
    expect(PurchaseInvoiceAccess.receivingWarehouseIds(_snapshot()), {1});
    final central = _snapshot(
      permissions: const {
        Permission('purchasing.view'),
        Permission('warehouse.central.access'),
      },
    );
    expect(PurchaseInvoiceAccess.receivingWarehouseIds(central), {1, 4});
  });
}
