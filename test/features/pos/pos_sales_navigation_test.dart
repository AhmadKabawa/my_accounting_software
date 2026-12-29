import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_counter_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_sale.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_expenses_page.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/pos/presentation/routing/pos_routes.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_return_page.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_go_routes.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/memory_storage.dart';
import '../sales/sales_fixtures.dart';
import 'pos_cashier_test_fixture.dart';

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));

  testWidgets('all shift actions keep the cashier workspace mounted', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(1440, 1000));

    final controller = cashierController(
      salesAccess: true,
      expenseAccess: true,
      hasHeldDraft: true,
    );
    await controller.addBasketTab();
    await controller.switchBasketTab(0);
    final basket = controller.basket!;
    final tabs = controller.basketTabs.toList();
    final access = controller.access;
    final scan = FakeScanService();
    final sales = TestSalesRepository();

    sl.registerSingleton<SalesRepository>(sales);
    sl.registerSingleton<ScanService>(scan);
    sl.registerSingleton<FlashMessages>(FlashMessages());
    sl.registerSingleton(AppSettingsManager(storage: MemoryStorage()));
    addTearDown(() async {
      await sl.unregister<AppSettingsManager>();
      await sl.unregister<FlashMessages>();
      await sl.unregister<ScanService>();
      await sl.unregister<SalesRepository>();
      await controller.close();
    });

    final router = GoRouter(
      initialLocation: PosRoutes.sale.path,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: PosRoutes.sale.path,
                  builder: (_, _) => PosSale(
                    controller: controller,
                    scanService: scan,
                    onExit: () {},
                    onClose: () {},
                    checkExpense: (_) async => null,
                    onAddExpense: (context, session) async {
                      expect(session, 7);
                      await showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(PosKeys.addExpense.en),
                          actions: [
                            AppButton(
                              PosKeys.backToSale,
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                GoRoute(
                  path: PosRoutes.shiftExpenses.path,
                  builder: (_, state) => PosShiftExpensesPage(
                    session: int.parse(state.pathParameters['id']!),
                    repository: controller.repo,
                    messages: sl<FlashMessages>(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(routes: buildSalesGoRoutes(access)),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: access,
        child: buildTestApp(
          locale: const Locale('en'),
          direction: TextDirection.ltr,
          router: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final saleState = tester.state(find.byType(PosSale));

    Future<void> openAction(PosKeys action) async {
      await tester.tap(
        action == PosKeys.shiftSales || action == PosKeys.salesReturn
            ? find.text(PosCounterKeys.sales.en)
            : find.byWidgetPredicate(
                (w) =>
                    w is AppIconButton &&
                    w.tooltipKey == PosCounterKeys.shiftTools,
              ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(action.en));
      await tester.pumpAndSettle();
    }

    Future<void> returnToSale([String? label]) async {
      await tester.tap(find.text(label ?? SalesKeys.backToPos.en));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(PosSale)), same(saleState));
      expect(controller.basket, same(basket));
      expect(controller.basketTabs, tabs);
      expect(controller.activeBasketTab, 0);
      expect(tester.takeException(), isNull);
    }

    await openAction(PosKeys.addExpense);
    expect(find.byType(AlertDialog), findsOneWidget);
    await returnToSale(PosKeys.backToSale.en);

    await openAction(PosKeys.shiftExpenses);
    expect(find.text('POS-EXPENSE-74'), findsWidgets);
    await returnToSale(PosKeys.backToSale.en);

    await openAction(PosKeys.shiftSales);
    expect(
      sales.searchQueries.first.effectiveFilters[SalesFilter.session]?.id,
      '7',
    );
    await returnToSale();

    sales.searchQueries.clear();
    await openAction(PosKeys.salesReturn);
    expect(
      sales.searchQueries.first.effectiveFilters[SalesFilter.branch]?.id,
      '1',
    );
    expect(
      sales.searchQueries.first.effectiveFilters[SalesFilter.session],
      isNull,
    );
    await tester.tap(find.text(invoice.number).first);
    await tester.pumpAndSettle();
    expect(find.byType(SalesReturnPage), findsOneWidget);
    await returnToSale();

    await tester.tap(find.text(PosKeys.held.en));
    await tester.pumpAndSettle();
    expect(find.text('DRAFT-702'), findsOneWidget);
    expect(sales.submitted, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
