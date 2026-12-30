import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_open.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_workspace_page.dart';

import '../../core/platform/print/print_test_fakes.dart';
import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

class _Api extends Mock implements IApiClient {}

class _ShiftRepo extends PosRepository {
  _ShiftRepo() : super(_Api());

  final requests = <(int, Completer<List<PosCashCurrency>>)>[];
  final opens = <(int, List<PosJson>, String)>[];
  final result = Completer<PosShiftOpenResult>();
  final shifts = <PosShiftSession>[];

  @override
  Future<List<PosCashCurrency>> openingCurrencies(int terminal) {
    final request = Completer<List<PosCashCurrency>>();
    requests.add((terminal, request));
    return request.future;
  }

  @override
  Future<List<PosJson>> currencies() async => [
    {
      'id': 3,
      'code': 'USD',
      'decimal_places': 2,
      'rounding_method': 'HALF_UP',
      'is_active': true,
    },
    {
      'id': 4,
      'code': 'EUR',
      'decimal_places': 2,
      'rounding_method': 'HALF_UP',
      'is_active': true,
    },
  ];

  @override
  Future<List<PosShiftSession>> sessions(
    String user, {
    bool manager = false,
  }) async => shifts;

  @override
  Future<PosShiftOpenResult> openShift(
    int terminal,
    List<PosJson> opening,
    String uuid,
  ) {
    opens.add((terminal, opening, uuid));
    return result.future;
  }

  @override
  Future<List<PosJson>> lists(
    int branch,
    int terminal, {
    int? customer,
  }) async => [
    {
      'price_list_id': 5,
      'currency_id': 3,
      'is_default': true,
      'name': 'Retail',
    },
  ];

  @override
  Future<PosJson> rpc(String name, PosJson args) async => {
    'discount_cap_percent': '10',
  };

  @override
  Future<List<PosJson>> rows(String name, PosJson args) async => [];
}

const _usd = PosCashCurrency(accountId: 20, currencyId: 3);
const _eur = PosCashCurrency(accountId: 21, currencyId: 4);

Finder _button(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

PosController _controller(_ShiftRepo repo) {
  final fixture = cashierController(repository: repo, secondCurrency: true);
  final c = PosController(
    repo: repo,
    access: fixture.access,
    storage: fixture.storage,
    network: fixture.network,
  );
  final access = c.access;
  final snapshot = access.state.snapshot!;
  when(() => access.state).thenReturn(
    AccessState(
      status: AccessStatus.ready,
      selectedBranchId: 1,
      snapshot: AccessSnapshot(
        userId: snapshot.userId,
        username: snapshot.username,
        email: null,
        isSuperAdmin: false,
        roles: const [],
        permissions: snapshot.permissions,
        branches: snapshot.branches,
        warehouses: const [],
        posTerminals: [
          const AccessPosTerminal(
            id: 9,
            code: 'B',
            name: 'Second',
            branchId: 1,
            isDefault: false,
          ),
          ...snapshot.posTerminals,
          const AccessPosTerminal(
            id: 10,
            code: 'C',
            name: 'Outside',
            branchId: 2,
            isDefault: false,
          ),
        ],
      ),
    ),
  );
  return c;
}

Future<GoRouter> _workspace(
  WidgetTester tester,
  PosController c, {
  double width = 900,
  bool rtl = false,
  bool dark = false,
}) async {
  final locale = Locale(rtl ? 'ar' : 'en');
  useTranslations(locale);
  setScreenSize(tester, Size(width, 900));
  final router = GoRouter(
    initialLocation: '/pos',
    routes: [
      GoRoute(
        path: '/pos',
        builder: (_, _) => PosWorkspacePage(
          createController: () => c,
          saleRoute: false,
          scanService: FakeScanService(),
          printer: testPrintService(
            settingsStore: PrinterSettingsStore(PrintTestStorage()),
            serial: FakeSerialGateway(),
            system: FakeSystemPrintTransport(),
          ),
        ),
      ),
      GoRoute(path: '/pos/sale', builder: (_, _) => const SizedBox.shrink()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      router: router,
      locale: locale,
      direction: rtl ? TextDirection.rtl : TextDirection.ltr,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      textScale: 1.3,
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return router;
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [true, false]) {
      for (final dark in [true, false]) {
        testWidgets('open shift at $width rtl=$rtl dark=$dark', (tester) async {
          final repo = _ShiftRepo();
          final c = _controller(repo);
          await _workspace(tester, c, width: width, rtl: rtl, dark: dark);
          expect(find.byType(PosShiftOpen), findsOneWidget);
          expect(repo.requests.single.$1, 8);
          expect(find.text('Outside'), findsNothing);
          expect(
            tester
                .widget<AppCard>(
                  find.byKey(const ValueKey('pos.open.terminal.8')),
                )
                .selected,
            isTrue,
          );
          final open = _button(PosKeys.open);
          expect(tester.widget<AppButton>(open).onPressed, isNull);
          repo.requests.single.$2.complete([_usd, _eur]);
          await tester.pumpAndSettle();
          final before = tester.getCenter(open);
          expect(find.text('USD'), findsOneWidget);
          expect(find.text('EUR'), findsOneWidget);
          final amount = find.byType(EditableText).last;
          await tester.ensureVisible(amount);
          await tester.enterText(amount, '19');
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          expect(tester.getCenter(open), before);
          expect(open.hitTestable(), findsOneWidget);
          await tester.tap(open);
          await tester.tap(open);
          await tester.pump();
          expect(repo.opens.single.$1, 8);
          expect(repo.opens.single.$2.last, {'currency_id': 4, 'amount': '19'});
          repo.result.completeError(StateError('opening failed'));
          await tester.pumpAndSettle();
          expect(tester.widget<EditableText>(amount).controller.text, '19');
          await tester.tap(open);
          await tester.pumpAndSettle();
          expect(repo.opens.length, 2);
          expect(repo.opens.first.$3, repo.opens.last.$3);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        });
      }
    }
  }

  testWidgets('resume goes to sale with the saved basket and guarded close', (
    tester,
  ) async {
    final repo = _ShiftRepo();
    final c = _controller(repo);
    final access = c.access;
    when(
      () => access.canOperate(const Permission('reconcile.cash')),
    ).thenReturn(true);
    const session = PosShiftSession({
      'id': 7,
      'pos_terminal_id': 8,
      'cashier_user_id': 'cashier',
      'opened_at': '2026-12-26T08:00:00Z',
      'pos_terminals': {'name': 'Till', 'branch_id': 1},
    });
    repo.shifts.add(session);
    final prior = cashierController().basket!;
    c.shift = session;
    c.basket = prior;
    c.basketTabs.add(prior);
    await c.persist();
    c.shift = null;
    final router = await _workspace(tester, c, width: 1200);
    await tester.pumpAndSettle();
    expect(repo.requests, isEmpty);
    expect(_button(PosKeys.open), findsNothing);
    expect(_button(PosKeys.shiftBalances), findsNothing);
    await tester.tap(_button(PosKeys.close));
    await tester.pumpAndSettle();
    expect(c.notice, PosKeys.basketMustBeHeldOrCleared);
    expect(c.basket, same(prior));
    await tester.tap(_button(PosKeys.resume));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/pos/sale');
    expect(c.basket?.uuid, prior.uuid);
    expect(c.basket?.lines.length, prior.lines.length);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('denied shift access cannot read currencies or open', (
    tester,
  ) async {
    final repo = _ShiftRepo();
    final c = _controller(repo);
    when(
      () => c.access.canOperate(const Permission('pos.session')),
    ).thenReturn(false);
    await _workspace(tester, c);
    await tester.pumpAndSettle();
    expect(c.notice, PosKeys.noPermission);
    expect(_button(PosKeys.open), findsNothing);
    expect(repo.requests, isEmpty);
    expect(repo.opens, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'discard stale response and previous values, retry the selected terminal',
    (tester) async {
      final repo = _ShiftRepo();
      final c = _controller(repo);
      await _workspace(tester, c);
      await tester.tap(find.text('Second'));
      await tester.pump();
      expect(repo.requests.last.$1, 9);
      repo.requests.last.$2.complete([_eur]);
      repo.requests.first.$2.completeError(StateError('late failure'));
      await tester.pumpAndSettle();
      expect(c.notice, isNull);
      expect(find.text('EUR'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '1234');
      await tester.tap(find.text('Till'));
      await tester.pump();
      expect(find.byType(EditableText), findsNothing);
      repo.requests.last.$2.completeError(StateError('cannot read'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppButton>(_button(PosKeys.open)).onPressed, isNull);
      await tester.tap(_button(PosKeys.retryOpeningCurrencies));
      await tester.pump();
      expect(repo.requests.last.$1, 8);
      repo.requests.last.$2.complete([]);
      await tester.pumpAndSettle();
      expect(find.text(PosKeys.noOpeningCurrencies.en), findsOneWidget);
      await tester.tap(_button(PosKeys.retryOpeningCurrencies));
      await tester.pump();
      repo.requests.last.$2.complete([_usd]);
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '0',
      );
      expect(repo.opens, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
