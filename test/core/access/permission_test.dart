import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/known_permission_codes.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';

void main() {
  group('Permission.covers', () {
    test('exact permission covers itself only', () {
      expect(Permissions.sales.view.covers(Permissions.sales.view), isTrue);
      expect(Permissions.sales.view.covers(Permissions.sales.post), isFalse);
    });

    test('module wildcard covers its module but not others', () {
      expect(Permissions.sales.all.covers(Permissions.sales.post), isTrue);
      expect(Permissions.sales.all.covers(Permissions.purchases.view), isFalse);
    });

    test('module wildcard does not match a module with the same prefix', () {
      expect(
        const Permission('sales.*').covers(const Permission('salesman.view')),
        isFalse,
      );
    });

    test('global wildcard covers a server permission', () {
      expect(Permission.all.covers(Permissions.journal.post), isTrue);
    });

    test('anyOf is covered by either matching permission', () {
      final requirement = Permission.anyOf([
        Permissions.fxRates.manage,
        Permissions.fxRates.manual,
      ]);
      expect(Permissions.fxRates.manage.covers(requirement), isTrue);
      expect(Permissions.fxRates.manual.covers(requirement), isTrue);
      expect(const Permission('fx.rate.view').covers(requirement), isFalse);
    });

    test('anyOf can be granted as a combined permission requirement', () {
      final combined = Permission.anyOf([
        Permissions.fxRates.manage,
        Permissions.fxRates.manual,
      ]);
      expect(combined.covers(Permissions.fxRates.manage), isTrue);
      expect(combined.covers(Permissions.fxRates.manual), isTrue);
      expect(combined.covers(const Permission('fx.rate.view')), isFalse);
    });

    test('of() builds module.action', () {
      expect(Permission.of('sales', PermissionAction.post).value, 'sales.post');
    });
  });

  test('typed permission groups contain only server catalog codes', () {
    final used = {
      Permissions.sales.view,
      Permissions.sales.create,
      Permissions.sales.discount,
      Permissions.sales.post,
      Permissions.sales.returnDocument,
      Permissions.purchases.view,
      Permissions.purchases.create,
      Permissions.purchases.post,
      Permissions.purchases.returnDocument,
      Permissions.inventory.view,
      Permissions.inventory.adjust,
      Permissions.inventory.transfer,
      Permissions.inventory.transferApprove,
      Permissions.inventory.viewOtherBranches,
      Permissions.parties.view,
      Permissions.parties.manage,
      Permissions.parties.quickAdd,
      Permissions.finance.view,
      Permissions.finance.manage,
      Permissions.finance.payments,
      Permissions.finance.expenses,
      Permissions.accounting.view,
      Permissions.accounting.manage,
      Permissions.accounting.post,
      Permissions.reports.view,
      Permissions.settings.manage,
      Permissions.users.manage,
      Permissions.organization.manage,
      Permissions.catalog.manage,
      Permissions.costs.view,
      Permissions.costs.manage,
      Permissions.discounts.exceptional,
      Permissions.fxRates.manage,
      Permissions.fxRates.manual,
      Permissions.hr.view,
      Permissions.hr.manage,
      Permissions.pos.manage,
      Permissions.pos.session,
      Permissions.pricing.manage,
      Permissions.payment.cancel,
      Permissions.reconcile.cash,
      Permissions.audit.view,
      Permissions.balance.adjust,
      Permissions.owner.transactions,
      Permissions.masterData.manage,
      const Permission('print.templates.manage'),
      Permissions.warehouse.centralAccess,
    };

    final codes = used.map((permission) => permission.value).toSet();
    expect(KnownPermissionCodes.values.containsAll(codes), isTrue);
  });
}
