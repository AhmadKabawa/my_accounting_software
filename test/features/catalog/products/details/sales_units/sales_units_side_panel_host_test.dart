import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_tab_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_sales_units_body_layout.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  ProductDetailsScope createScope({SalesUnitsViewController? controller}) =>
      ProductDetailsScope(
        productId: 42,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        salesUnitsViewController: controller,
      );

  testWidgets('primary header sends the price action to the tab opener', (
    tester,
  ) async {
    setScreenSize(tester, const Size(800, 900));
    final controller = SalesUnitsViewController(
      initialTab: SalesUnitsTab.price,
    );
    final scope = createScope(controller: controller);
    addTearDown(scope.dispose);
    SalesUnitsAction? received;
    var alertsOpened = false;
    scope.salesUnitsPanelOpeners[SalesUnitsTab.price] = (action) {
      received = action;
    };
    scope.salesUnitsAlertsOpeners[SalesUnitsTab.price] = () {
      alertsOpened = true;
    };
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductSalesUnitsBodyLayout(
            tabs: const Text('price content'),
            scope: scope,
            previewColumnBuilder: ({required isDesktop}) =>
                const Text('preview'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Pricing'));
    expect(received, SalesUnitsAction.price);
    // The alert affordance is a separate callback and does not change the task.
    scope.salesUnitsAlertsOpeners[SalesUnitsTab.price]?.call();
    expect(alertsOpened, isTrue);
    expect(received, SalesUnitsAction.price);
    expect(tester.takeException(), isNull);
  });

  test('each tab maps its primary button to the correct panel task', () {
    expect(salesUnitsPrimaryPanelAction(SalesUnitsTab.variants), isNull);
    expect(
      salesUnitsPrimaryPanelAction(SalesUnitsTab.price),
      SalesUnitsAction.price,
    );
    expect(
      salesUnitsPrimaryPanelAction(SalesUnitsTab.barcode),
      SalesUnitsAction.generateBarcode,
    );
    expect(
      salesUnitsPrimaryPanelAction(SalesUnitsTab.quantity),
      SalesUnitsAction.labels,
    );
    expect(salesUnitsPrimaryPanelAction(SalesUnitsTab.summary), isNull);
  });

  testWidgets('price tab header indicates immediate saving', (tester) async {
    setScreenSize(tester, const Size(800, 900));
    final controller = SalesUnitsViewController(
      initialTab: SalesUnitsTab.price,
    );
    final scope = createScope(controller: controller);
    addTearDown(scope.dispose);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductSalesUnitsBodyLayout(
            tabs: const Text('price content'),
            scope: scope,
            previewColumnBuilder: ({required isDesktop}) =>
                const Text('preview'),
          ),
        ),
      ),
    );
    expect(find.text('Sales units'), findsOneWidget);
    expect(find.text('Saved immediately'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop keeps the preview closed until asked', (tester) async {
    setScreenSize(tester, const Size(1366, 900));
    final scope = createScope();
    addTearDown(scope.dispose);

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductSalesUnitsBodyLayout(
            tabs: const Text('variants content'),
            scope: scope,
            previewColumnBuilder: ({required isDesktop}) =>
                Text(isDesktop ? 'default preview' : 'mobile preview'),
          ),
        ),
      ),
    );

    expect(find.text('variants content'), findsOneWidget);
    expect(find.text('Sales units'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sales units')).dy,
      lessThan(tester.getTopLeft(find.text('variants content')).dy),
    );
    expect(find.text('default preview'), findsNothing);
    final before = tester.getRect(find.text('variants content'));

    scope.salesUnitsPreviewOpen.value = true;
    await tester.pumpAndSettle();
    expect(find.text('default preview'), findsOneWidget);
    // The dock reserves real space instead of covering table columns.
    final after = tester.getRect(find.text('variants content'));
    expect(after.width, lessThan(before.width));
    expect(
      after.overlaps(tester.getRect(find.text('default preview'))),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('rowEdit and bulkEdit use their respective side-panel slots', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    final scope = createScope();
    addTearDown(scope.dispose);

    scope.desktopSidePanel.value = (_) => const Text('row editor');
    scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.rowEdit;

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductSalesUnitsBodyLayout(
            tabs: const Text('variants content'),
            scope: scope,
            previewColumnBuilder: ({required isDesktop}) =>
                const Text('preview slot'),
          ),
        ),
      ),
    );
    expect(find.text('row editor'), findsOneWidget);
    expect(find.text('preview slot'), findsNothing);

    scope.desktopSidePanel.value = (_) => const Text('bulk editor');
    scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
    await tester.pump();
    expect(find.text('bulk editor'), findsOneWidget);
    expect(find.text('row editor'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile row editor opens as a bottom sheet', (tester) async {
    setScreenSize(tester, const Size(390, 844));
    final scope = createScope();
    addTearDown(scope.dispose);
    scope.desktopSidePanel.value = (_) => const Text('mobile row editor');
    scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.rowEdit;

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductSalesUnitsBodyLayout(
            tabs: const Text('mobile variants content'),
            scope: scope,
            previewColumnBuilder: ({required isDesktop}) =>
                const Text('preview slot'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('mobile row editor'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tablet row editor docks when the remaining table width is sufficient',
    (tester) async {
      setScreenSize(tester, const Size(1024, 900));
      final scope = createScope();
      addTearDown(scope.dispose);
      scope.desktopSidePanel.value = (_) => const Text('tablet editor');
      scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.rowEdit;

      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: ProductSalesUnitsBodyLayout(
              tabs: const Text('tablet content'),
              scope: scope,
              previewColumnBuilder: ({required isDesktop}) =>
                  const Text('preview slot'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('tablet editor'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mobile selection bar remains accessible for the quantity tab', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    final controller = SalesUnitsViewController(
      initialTab: SalesUnitsTab.quantity,
    );
    final scope = createScope(controller: controller);
    addTearDown(scope.dispose);
    SalesUnitsAction? received;
    var opened = false;
    scope.salesUnitsPanelOpeners[SalesUnitsTab.quantity] = (action) {
      opened = true;
      received = action;
    };
    controller.setSelectedRowKeys({'id:5'});

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductSalesUnitsBodyLayout(
            tabs: const Text('quantity content'),
            scope: scope,
            previewColumnBuilder: ({required isDesktop}) =>
                const Text('preview'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Actions'), findsOneWidget);
    expect(
      tester
          .getRect(find.text('1 selected'))
          .overlaps(tester.getRect(find.text('quantity content'))),
      isFalse,
    );
    await tester.tap(find.text('Actions'));
    expect(opened, isTrue);
    expect(received, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'an open panel follows the active tab while preserving the query and selection',
    (tester) async {
      setScreenSize(tester, const Size(1366, 900));
      final controller = SalesUnitsViewController();
      final scope = createScope(controller: controller);
      addTearDown(scope.dispose);
      final actions = <SalesUnitsTab, SalesUnitsAction?>{};
      for (final tab in SalesUnitsTab.values) {
        scope.salesUnitsPanelOpeners[tab] = (action) {
          actions[tab] = action;
          controller.panelAction = action;
          scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.tasks;
          scope.desktopSidePanel.value = (_) =>
              Text('Open task for ${tab.name}');
        };
      }
      scope.salesUnitsPanelOpeners[SalesUnitsTab.variants]!(
        SalesUnitsAction.labels,
      );

      controller
        ..setSearch('navy')
        ..setColorFilter('id:7')
        ..setStatusFilter(SalesUnitsStatusFilter.active)
        ..setPriceListFilter({2})
        ..setBarcodePresenceFilter(SalesUnitsBarcodePresenceFilter.missingOnly)
        ..setQuantityFilter(SalesUnitsQuantityFilter.outOfStock)
        ..toggleSelectionMode()
        ..setSelectedRowKeys({'id:5'})
        ..toggleFilters();

      const tabs = [
        SalesUnitsTab.variants,
        SalesUnitsTab.price,
        SalesUnitsTab.barcode,
        SalesUnitsTab.quantity,
      ];

      late StateSetter updateTabs;
      await tester.pumpWidget(
        buildTestApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              updateTabs = setState;
              return Scaffold(
                body: ProductSalesUnitsBodyLayout(
                  tabs: Text('tab ${controller.state.activeTab.name}'),
                  scope: scope,
                  previewColumnBuilder: ({required isDesktop}) =>
                      const Text('preview'),
                ),
              );
            },
          ),
        ),
      );

      for (var index = 0; index < tabs.length; index++) {
        if (index > 0) {
          controller.setTab(tabs[index], canViewCosts: true);
          updateTabs(() {});
          await tester.pumpAndSettle();
        }
        final state = controller.state;
        expect(state.activeTab, tabs[index]);
        expect(state.query.search, 'navy');
        expect(state.query.colorKey, 'id:7');
        expect(state.query.status, SalesUnitsStatusFilter.active);
        expect(state.query.priceListIds, {2});
        expect(
          state.query.barcodePresence,
          SalesUnitsBarcodePresenceFilter.missingOnly,
        );
        expect(state.query.quantity, SalesUnitsQuantityFilter.outOfStock);
        expect(state.selectionMode, isTrue);
        expect(state.selectedRowKeys, {'id:5'});
        expect(state.showFilters, isTrue);
        expect(find.text('Open task for ${tabs[index].name}'), findsOneWidget);
        expect(find.text('tab ${tabs[index].name}'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      expect(actions, {
        SalesUnitsTab.variants: SalesUnitsAction.labels,
        SalesUnitsTab.price: SalesUnitsAction.price,
        SalesUnitsTab.barcode: SalesUnitsAction.generateBarcode,
        SalesUnitsTab.quantity: SalesUnitsAction.labels,
      });
      controller.setTab(SalesUnitsTab.summary, canViewCosts: true);
      await tester.pumpAndSettle();
      expect(find.text('Open task for quantity'), findsNothing);
      expect(controller.state.selectedRowKeys, {'id:5'});
    },
  );

  for (final width in [390.0, 800.0, 1366.0]) {
    testWidgets('editor uses the requested width and height at $width', (
      tester,
    ) async {
      setScreenSize(tester, Size(width, 900));
      final scope = createScope();
      addTearDown(scope.dispose);
      const panelKey = ValueKey('panel geometry');
      scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.tasks;
      scope.desktopSidePanel.value = (_) =>
          const SizedBox.expand(key: panelKey);
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: ProductSalesUnitsBodyLayout(
              tabs: const Text('Variants'),
              scope: scope,
              previewColumnBuilder: ({required isDesktop}) =>
                  const Text('Preview'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final panel = tester.getSize(find.byKey(panelKey));
      expect(
        panel.width,
        width == 1366
            ? 420
            : width == 800
            ? 320
            : width,
      );
      expect(panel.height, lessThanOrEqualTo(width == 390 ? 720 : 780));
      expect(panel.height, greaterThan(0));
      expect(tester.takeException(), isNull);
    });
  }
}
