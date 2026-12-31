import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/routing/route_registry.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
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

  AppDestination section(AppKey label) =>
      appDestinations.singleWhere((d) => d.item.label == label);
  List<String> pathsOf(AppDestination d) => [
    for (final child in d.item.children) child.path,
  ];

  test('the menu has ten modules in order and hides the profile', () {
    expect(
      [
        for (final d in appDestinations)
          if (d.showInNavigation) d.item.label.key,
      ],
      [
        'nav.home',
        'pos.title',
        'sales.sales',
        'nav.purchasing',
        'nav.productsPricing',
        'nav.inventory',
        'nav.finance',
        'nav.accounting',
        'nav.settings',
        'salesPortal.title',
      ],
    );
    expect(section(NavKeys.person).showInNavigation, isFalse);
    expect(
      {for (final d in appDestinations) ...d.branches},
      {for (var i = 0; i < 13; i++) i},
    );
  });

  test('every page has one menu entry and a registered route', () {
    expect(pathsOf(section(SalesKeys.sales)), ['/sales', '/parties/customers']);
    expect(pathsOf(section(NavKeys.purchasing)), [
      '/purchasing/invoices',
      '/purchasing/returns',
      '/parties/suppliers',
    ]);
    expect(pathsOf(section(NavKeys.inventory)), [
        '/inventory',
      '/inventory/balances',
      '/inventory/transfers',
      '/inventory/damaged',
      '/inventory/adjustments',
      '/inventory/reorder-levels',
    ]);
    expect(pathsOf(section(NavKeys.productsPricing)), [
      '/catalog/products',
      '/catalog',
      '/pricing/price-lists',
      '/pricing/price-rules',
      '/pricing/costs',
      '/pricing/alerts',
    ]);
    expect(pathsOf(section(NavKeys.finance)), contains('/finance/balances'));
    expect(
      pathsOf(section(NavKeys.purchasing)),
      isNot(contains('/finance/balances')),
    );
    final paths = appDestinations.expand(pathsOf).toList();
    expect(paths.toSet().length, paths.length);
    expect(registeredRoutes.map((r) => r.path), containsAll(paths));
  });

  test('portal navigation requires its own access grant', () {
    Iterable<int> visible(String grant) =>
        filterDestinations(appDestinations, Permission(grant).covers)
            .map((destination) => destination.branchIndex);
    expect(visible('sales_portal.access'), contains(12));
    expect(visible('sales_portal.order'), isNot(contains(12)));
    expect(visible('sales.create'), isNot(contains(12)));
    expect(visible('sales_portal.access'), isNot(contains(10)));
  });

  test('no two visible entries share an icon', () {
    final icons = [
      for (final d in appDestinations)
        if (d.showInNavigation) ...[
          d.item.icon,
          for (final child in d.item.children) child.icon,
        ],
    ];
    expect(icons.toSet().length, icons.length);
  });

  test('owner and transfer entries follow their independent read grants', () {
    Iterable<String?> paths(String grant) => filterDestinations(
      appDestinations, Permission(grant).covers,
    ).expand(pathsOf);
    expect(paths('owner.transactions'), contains('/parties/owners'));
    expect(paths('owner.transactions'), isNot(contains('/finance/transfers')));
    for (final grant in ['finance.view', 'finance.manage', 'accounting.view']) {
      expect(paths(grant), contains('/finance/transfers'), reason: grant);
    }
    expect(paths('accounting.view'), contains('/parties/owners'));
    expect(paths('parties.view'), isNot(contains('/parties/owners')));
    expect(paths('parties.view'), isNot(contains('/finance/transfers')));
  });

  test('parties.view alone still reaches customers and suppliers', () {
    final visible = filterDestinations(
      appDestinations,
      const Permission('parties.view').covers,
    );
    final sales = visible.singleWhere((d) => d.item.label == SalesKeys.sales);
    final purchasing = visible.singleWhere(
      (d) => d.item.label == NavKeys.purchasing,
    );
    expect(pathsOf(sales), ['/parties/customers']);
    expect(pathsOf(purchasing), ['/parties/suppliers']);
    expect(sales.landingPath, '/parties/customers');
    expect(purchasing.landingPath, '/parties/suppliers');
  });

  test('a section opens its primary branch when its root page is visible', () {
    expect(section(SalesKeys.sales).landingPath, isNull);
    expect(section(NavKeys.purchasing).landingPath, isNull);
    expect(section(NavKeys.settings).landingPath, isNull);
    expect(section(NavKeys.accounting).landingPath, '/accounting/chart');
  });

  test('POS preserves checkout and exposes history with separate grants', () {
    final pos = appDestinations.singleWhere(
      (d) => d.item.label.key == 'pos.title',
    );
    expect(pos.branchIndex, 10);
    expect(pathsOf(pos), ['/pos', '/pos/shifts']);
    expect(pos.landingPath, isNull);
    expect(pos.item.children.first.exact, isTrue);
    expect(pos.item.children.first.alsoActiveFor, contains('/pos/sale'));
    expect(
      registeredRoutes.map((r) => r.path),
      containsAll(['/pos', '/pos/sale', '/pos/shifts', '/pos/shifts/:id']),
    );
    Iterable<AppDestination> visible(String grant) => filterDestinations(
      appDestinations,
      Permission(grant).covers,
    ).where((d) => d.item.label.key == 'pos.title');
    for (final grant in ['pos.session', 'pos.manage']) {
      final destination = visible(grant).single;
      expect(pathsOf(destination), ['/pos', '/pos/shifts']);
      expect(destination.landingPath, isNull);
    }
    final historyOnly = visible('accounting.post').single;
    expect(pathsOf(historyOnly), ['/pos/shifts']);
    expect(historyOnly.landingPath, '/pos/shifts');
    expect(visible('inventory.view'), isEmpty);
  });

  test('a module groups either all of its children or none', () {
    for (final destination in appDestinations) {
      final grouped = {
        for (final child in destination.item.children) child.group != null,
      };
      expect(
        grouped.length,
        lessThanOrEqualTo(1),
        reason: destination.item.label.key,
      );
    }
  });

  test('branch read grants Org visibility without org.manage', () {
    List<String> orgPaths(Set<Permission> grants, {bool branchRead = false}) =>
        filterDestinations(
              appDestinations,
              (required) => grants.any((grant) => grant.covers(required)),
              hasBranchRead: branchRead,
            )
            .singleWhere((d) => d.item.label == NavKeys.settings)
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
        (d) => d.item.label == NavKeys.settings,
      );
      expect(
        admin.item.children.map((c) => c.path),
        isNot(contains('/settings/printing/templates')),
      );
      expect(
        visible.map((d) => d.item.label),
        isNot(contains(SalesKeys.sales)),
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
      expect(pathsOf(purchasing), ['/purchasing/returns']);
      expect(purchasing.landingPath, '/purchasing/returns');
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
        '/inventory',
        '/inventory/balances',
        '/inventory/transfers',
        '/inventory/damaged',
        '/inventory/adjustments',
        '/inventory/reorder-levels',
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
      ).singleWhere((d) => d.item.label == NavKeys.accounting);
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
