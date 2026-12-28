import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/routing/route_registry.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_navigation_bar/app_navigation_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/shell/destinations.dart';

void main() {
  const destinations = [
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 0,
      permission: Permission('sales.view'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 1,
      permission: Permission('purchasing.view'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 2,
      permission: Permission('inventory.view'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 3,
      permission: Permission('catalog.manage'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 4,
      permission: Permission('finance.view'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 5,
      permission: Permission('accounting.view'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 6,
      permission: Permission('reports.view'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 7,
      permission: Permission('audit.view'),
    ),
    AppDestination(
      item: NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
      branchIndex: 8,
      permission: Permission('users.manage'),
    ),
  ];

  const rolePermissions = <String, Set<Permission>>{
    'SUPER_ADMIN': {
      Permission('sales.view'),
      Permission('purchasing.view'),
      Permission('inventory.view'),
      Permission('catalog.manage'),
      Permission('finance.view'),
      Permission('accounting.view'),
      Permission('reports.view'),
      Permission('audit.view'),
      Permission('users.manage'),
    },
    'MANAGER': {
      Permission('sales.view'),
      Permission('purchasing.view'),
      Permission('inventory.view'),
      Permission('catalog.manage'),
      Permission('finance.view'),
      Permission('accounting.view'),
      Permission('reports.view'),
      Permission('audit.view'),
    },
    'CASHIER': {Permission('sales.view'), Permission('inventory.view')},
    'WAREHOUSE': {
      Permission('purchasing.view'),
      Permission('inventory.view'),
      Permission('catalog.manage'),
    },
    'ACCOUNTANT': {
      Permission('sales.view'),
      Permission('purchasing.view'),
      Permission('inventory.view'),
      Permission('finance.view'),
      Permission('accounting.view'),
      Permission('reports.view'),
      Permission('audit.view'),
    },
    'PURCHASER': {
      Permission('purchasing.view'),
      Permission('inventory.view'),
      Permission('catalog.manage'),
      Permission('reports.view'),
    },
    'AUDITOR': {
      Permission('sales.view'),
      Permission('purchasing.view'),
      Permission('inventory.view'),
      Permission('finance.view'),
      Permission('accounting.view'),
      Permission('reports.view'),
      Permission('audit.view'),
    },
  };

  test('catalog sidebar keeps product-definition entries grouped', () {
    final children = appDestinations[1].item.children;
    final productDefinition = children
        .where((item) => item.group?.key == 'cataloghub.groupProductDefinition')
        .map((item) => item.path)
        .toList();
    expect(productDefinition, [
      '/catalog/brands',
      '/catalog/products',
      '/catalog/categories',
      '/catalog/product-types',
      '/catalog/units',
    ]);
  });

  test('catalog sidebar exposes Attributes route', () {
    final children = appDestinations[1].item.children;
    expect(children.any((item) => item.path == '/catalog/attributes'), isTrue);
  });

  test('ERP modules and routes have one sidebar owner each', () {
    expect(appDestinations.map((d) => d.branchIndex), [
      ...List.generate(10, (i) => i),
      10,
      11,
    ]);
    expect(appDestinations.first.item.children, isEmpty);
    final sales = appDestinations.singleWhere(
      (destination) => destination.item.label.key == 'sales.sales',
    );
    expect(sales.branchIndex, 11);
    expect(sales.permission, const Permission('sales.view'));
    expect(allRoutes.where((route) => route.path == '/sales'), hasLength(1));
    final children = {
      for (final d in appDestinations)
        d.item.label.key: d.item.children.map((c) => c.path).toList(),
    };
    expect(children['nav.inventory'], [
      '/inventory/balances',
      '/inventory/damaged',
      '/inventory/adjustments',
      '/inventory/reorder-levels',
      '/inventory/transfers',
    ]);
    expect(children['nav.parties'], [
      '/parties/customers',
      '/parties/suppliers',
    ]);
    expect(children['nav.purchasing'], [
      '/purchasing/invoices',
      '/purchasing/returns',
    ]);
    expect(children['nav.finance'], [
      '/finance/accounts',
      '/finance/cashboxes',
      '/finance/banks',
      '/finance/payments',
      '/finance/expenses',
      '/finance/expenses/review',
      '/finance/payroll',
      '/finance/deferred-expenses',
      '/finance/fx-revaluation',
      '/finance/categories-reasons',
      '/accounting/chart',
      '/accounting/mapping',
      '/accounting/journal',
      '/accounting/periods',
      '/finance/balances',
      '/finance/balance-adjustments',
    ]);
    expect(children['nav.organization'], [
      '/org/branches',
      '/org/pos-terminals',
      '/org/employees',
      '/finance/currencies',
      '/finance/exchange-rates',
    ]);
    expect(children['nav.administration'], [
      '/settings/system',
      '/settings/printing/templates',
      '/settings/printing',
    ]);
    final paths = children.values.expand((paths) => paths).toList();
    expect(paths.toSet().length, paths.length);
    expect(registeredRoutes.map((r) => r.path), containsAll(paths));
  });

  test('POS is a distinct, permission-scoped standalone destination', () {
    final pos = appDestinations.singleWhere(
      (d) => d.item.label.key == 'pos.title',
    );
    expect(pos.branchIndex, 10);
    expect(pos.item.children, isEmpty);
    expect(
      registeredRoutes.map((r) => r.path),
      containsAll(['/pos', '/pos/sale']),
    );
    expect(
      filterDestinations(
        appDestinations,
        const Permission('pos.session').covers,
      ),
      contains(pos),
    );
    expect(
      filterDestinations(
        appDestinations,
        const Permission('pos.manage').covers,
      ),
      contains(pos),
    );
    expect(
      filterDestinations(
        appDestinations,
        const Permission('inventory.view').covers,
      ),
      isNot(contains(pos)),
    );
  });

  test('every module child is assigned to a collapsible section group', () {
    for (final destination in appDestinations) {
      for (final child in destination.item.children) {
        expect(
          child.group,
          isNotNull,
          reason: '${destination.item.label.key}: ${child.path}',
        );
      }
    }
  });

  test('branch read grants Org visibility without org.manage', () {
    List<String> orgPaths(Set<Permission> grants, {bool branchRead = false}) =>
        filterDestinations(
              appDestinations,
              (required) => grants.any((grant) => grant.covers(required)),
              hasBranchRead: branchRead,
            )
            .singleWhere((d) => d.item.label == NavKeys.organization)
            .item
            .children
            .map((child) => child.path)
            .toList();
    expect(orgPaths({}), isNot(contains('/org/branches')));
    expect(orgPaths({}), isNot(contains('/org/pos-terminals')));
    expect(
      orgPaths({const Permission('pos.manage')}),
      contains('/org/pos-terminals'),
    );
    expect(
      orgPaths({const Permission('org.manage')}),
      isNot(contains('/org/pos-terminals')),
    );
    expect(orgPaths({}, branchRead: true), contains('/org/branches'));
    expect(
      orgPaths({const Permission('org.manage')}),
      contains('/org/branches'),
    );
    expect(
      orgPaths({const Permission('warehouse.central.access')}),
      contains('/org/branches'),
    );
  });

  test(
    'restricted children follow read permissions, not manage-only rights',
    () {
      final visible = filterDestinations(
        appDestinations,
        (required) => const Permission('finance.view').covers(required),
      );
      final finance = visible.singleWhere(
        (d) => d.item.label == NavKeys.finance,
      );
      expect(
        finance.item.children.map((c) => c.path),
        contains('/finance/accounts'),
      );
      expect(
        finance.item.children.map((c) => c.path),
        contains('/finance/cashboxes'),
      );
      final admin = visible.singleWhere(
        (d) => d.item.label == NavKeys.administration,
      );
      expect(
        admin.item.children.map((c) => c.path),
        isNot(contains('/settings/printing/templates')),
      );
      expect(
        visible.map((d) => d.item.label),
        isNot(contains(NavKeys.parties)),
      );
    },
  );

  test('payroll has one sidebar entry and requires payroll read access', () {
    Iterable<String?> financeChildren(Permission grant) =>
        filterDestinations(appDestinations, grant.covers)
            .singleWhere(
              (destination) => destination.item.label == NavKeys.finance,
            )
            .item
            .children
            .map((child) => child.path);

    expect(
      financeChildren(const Permission('finance.view')),
      isNot(contains('/finance/payroll')),
    );
    expect(
      financeChildren(const Permission('finance.manage')),
      contains('/finance/payroll'),
    );
    expect(
      financeChildren(const Permission('accounting.manage')),
      contains('/finance/payroll'),
    );
  });

  test(
    'purchasing return grant exposes only the purchase return destination',
    () {
      final visible = filterDestinations(
        appDestinations,
        const Permission('purchasing.return').covers,
      );
      final purchasing = visible.singleWhere(
        (d) => d.item.label == NavKeys.purchasing,
      );
      expect(purchasing.item.children.map((child) => child.path), [
        '/purchasing/returns',
      ]);
    },
  );

  test(
    'inventory sidebar maintains separate grants for balances, counts and reorder levels',
    () {
      Iterable<String?> inventoryChildren(String grant) =>
          filterDestinations(appDestinations, Permission(grant).covers)
              .where(
                (destination) => destination.item.label == NavKeys.inventory,
              )
              .expand((destination) => destination.item.children)
              .map((child) => child.path);

      expect(inventoryChildren('inventory.view'), [
        '/inventory/balances',
        '/inventory/damaged',
        '/inventory/adjustments',
        '/inventory/reorder-levels',
        '/inventory/transfers',
      ]);
      for (final grant in ['inventory.adjust', 'accounting.view']) {
        expect(inventoryChildren(grant), [
          '/inventory/adjustments',
        ], reason: grant);
      }
      for (final grant in [
        'reports.view',
        'inventory.transfer',
        'inventory.transfer.approve',
      ]) {
        expect(inventoryChildren(grant), [
          '/inventory/transfers',
        ], reason: grant);
      }
    },
  );

  test(
    'balance adjustments have one owner and follow the real read grants',
    () {
      const path = '/finance/balance-adjustments';
      Iterable<String?> financeChildren(Permission grant) =>
          filterDestinations(appDestinations, grant.covers)
              .singleWhere(
                (destination) => destination.item.label == NavKeys.finance,
              )
              .item
              .children
              .map((child) => child.path);
      for (final grant in [
        'accounting.view',
        'parties.view',
        'balance.adjust',
        'finance.view',
      ]) {
        expect(
          financeChildren(Permission(grant)).where((p) => p == path),
          hasLength(1),
          reason: grant,
        );
      }
      expect(
        financeChildren(const Permission('reports.view')),
        isNot(contains(path)),
      );
      expect(
        financeChildren(const Permission('accounting.post')),
        isNot(contains(path)),
      );
    },
  );

  test(
    'accounting post-only grant exposes journal but not periods or chart',
    () {
      final finance = filterDestinations(
        appDestinations,
        const Permission('accounting.post').covers,
      ).singleWhere((d) => d.item.label == NavKeys.finance);
      final paths = finance.item.children.map((c) => c.path);
      expect(paths, contains('/accounting/journal'));
      expect(paths, isNot(contains('/accounting/periods')));
      expect(paths, isNot(contains('/accounting/chart')));
    },
  );

  test('filters destinations for each documented system role', () {
    expect(rolePermissions.keys, {
      'SUPER_ADMIN',
      'MANAGER',
      'CASHIER',
      'WAREHOUSE',
      'ACCOUNTANT',
      'PURCHASER',
      'AUDITOR',
    });
    for (final entry in rolePermissions.entries) {
      final visible = filterDestinations(destinations, entry.value.contains);
      expect(
        visible.map((destination) => destination.permission).toSet(),
        entry.value,
        reason: entry.key,
      );
    }
  });
}
