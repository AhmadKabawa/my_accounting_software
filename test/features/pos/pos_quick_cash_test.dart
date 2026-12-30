import 'dart:async';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_sale.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

Future<void> _sale(WidgetTester tester, PosController controller) async {
  setScreenSize(tester, const Size(1600, 1000));
  await tester.pumpWidget(
    buildTestApp(
      direction: TextDirection.ltr,
      home: BlocBuilder<PosController, int>(
        bloc: controller,
        builder: (_, _) => PosSale(
          controller: controller,
          scanService: FakeScanService(),
          onExit: () {},
          onClose: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('F4 posts one exact cash tender', (tester) async {
    final checkout = CashierCheckoutHarness();
    final controller = cashierController(checkout: checkout);
    final uuid = controller.basket!.uuid;
    await _sale(tester, controller);

    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();

    expect(checkout.previews, 1);
    expect(checkout.submissions, 1);
    final request = checkout.request!;
    expect(request['p_uuid'], uuid);
    expect(request['p_session'], 7);
    expect(request['p_expected_total'], '50.00');
    expect(request['p_accept_credit'], isFalse);
    expect(request['p_change'], isNull);
    expect(request['p_tenders'], [
      {'method': 'CASH', 'amount': '50', 'account_id': 20},
    ]);
    expect(checkout.previewRequest!['p_tenders'], request['p_tenders']);
    expect(controller.lastReceipt?['status'], 'POSTED');
    expect(controller.lastReceipt?['uuid'], uuid);
    expect(controller.lastReceipt?['invoice_number'], 'POS-QUICK-1');
    expect(controller.basket!.uuid, isNot(uuid));
    expect(controller.basket!.lines, isEmpty);
    expect(controller.basket!.pending, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('F4 opens payment details when the cash account is missing', (
    tester,
  ) async {
    final checkout = CashierCheckoutHarness(cashAccounts: 0);
    final controller = cashierController(checkout: checkout);
    await _sale(tester, controller);

    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();

    expect(checkout.previews, 0);
    expect(checkout.submissions, 0);
    expect(controller.notice, PosKeys.cashAccountMissing);
    expect(find.byType(PosPayment), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('repeated F4 does not submit twice', (tester) async {
    final gate = Completer<void>();
    final checkout = CashierCheckoutHarness(previewGate: gate);
    final controller = cashierController(checkout: checkout);
    await _sale(tester, controller);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.f4);
    await tester.pump();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.f4);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.f4);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pump();
    expect(checkout.previews, 1);
    expect(checkout.submissions, 0);
    gate.complete();
    await tester.pumpAndSettle();
    expect(checkout.submissions, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('F4 waits for confirmation of a new server total', (tester) async {
    final checkout = CashierCheckoutHarness(total: '53.75');
    final controller = cashierController(checkout: checkout);
    await _sale(tester, controller);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();

    expect(find.text(PosKeys.serverTotalChanged.en), findsOneWidget);
    expect(checkout.previews, 0);
    expect(checkout.submissions, 0);
    await tester.tap(find.byWidgetPredicate(
      (w) => w is AppButton && w.labelKey == PosKeys.confirm,
    ));
    await tester.pumpAndSettle();
    expect(checkout.submissions, 1);
    expect(checkout.request!['p_expected_total'], '53.75');
    expect(checkout.request!['p_tenders'], [
      {'method': 'CASH', 'amount': '53.75', 'account_id': 20},
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lost checkout and status replies keep the same pending sale', (
    tester,
  ) async {
    final checkout = CashierCheckoutHarness(loseResponse: true);
    final controller = cashierController(checkout: checkout);
    final uuid = controller.basket!.uuid;
    await _sale(tester, controller);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();
    expect(controller.basket!.pending?['p_uuid'], uuid);
    expect(controller.notice, PosKeys.uncertain);
    expect(controller.online, isFalse);
    expect(controller.lastReceipt, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();
    expect(checkout.statusChecks, 1);
    expect(checkout.submissions, 1);

    checkout.recovered = true;
    await controller.checkNetwork();
    await tester.pumpAndSettle();
    await tester.tap(find.byWidgetPredicate(
      (w) => w is AppButton && w.labelKey == PosKeys.recover,
    ));
    await tester.pumpAndSettle();
    expect(checkout.statusChecks, 2);
    expect(checkout.submissions, 1);
    expect(controller.lastReceipt?['uuid'], uuid);
    expect(controller.basket!.uuid, isNot(uuid));
    expect(controller.basket!.lines, isEmpty);
    expect(controller.basket!.pending, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('F4 requires payment permission even from the keyboard', (
    tester,
  ) async {
    final flow = CashierCheckoutHarness();
    final c = cashierController(checkout: flow);
    when(() => c.access.canOperate(const Permission('finance.payments')))
        .thenReturn(false);
    await _sale(tester, c);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();
    expect(c.draft, isNull);
    expect(flow.previews, 0);
    expect(flow.submissions, 0);
  });

  testWidgets('F4 leaves ambiguous cash accounts for manual review', (
    tester,
  ) async {
    final flow = CashierCheckoutHarness(cashAccounts: 2);
    final c = cashierController(checkout: flow);
    await _sale(tester, c);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();
    expect(c.notice, PosKeys.cashAccountAmbiguous);
    expect(find.byType(PosPayment), findsOneWidget);
    expect(flow.previews, 0);
    expect(flow.submissions, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('F4 ignores a preview after the basket has changed', (
    tester,
  ) async {
    final gate = Completer<void>();
    final flow = CashierCheckoutHarness(previewGate: gate);
    final c = cashierController(checkout: flow);
    await _sale(tester, c);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pump();
    expect(flow.previews, 1);
    await c.newSale();
    final fresh = c.basket;
    gate.complete();
    await tester.pumpAndSettle();
    expect(flow.submissions, 0);
    expect(c.basket, same(fresh));
    expect(c.lastReceipt, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('F8 locks the sale and keeps the receipt after completion', (
    tester,
  ) async {
    final flow = CashierCheckoutHarness();
    final c = cashierController(checkout: flow);
    final uuid = c.basket!.uuid;
    await _sale(tester, c);
    await tester.sendKeyEvent(LogicalKeyboardKey.f8);
    await tester.pumpAndSettle();
    expect(find.byType(PosPayment), findsOneWidget);
    expect(tester.widget<PosPayment>(find.byType(PosPayment)).onDismiss, isNotNull);
    expect(flow.previews, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.f9);
    await tester.pumpAndSettle();
    expect(c.basket!.uuid, uuid);
    expect(flow.submissions, 0);
    await tester.tap(find.byWidgetPredicate(
      (w) => w is AppButton && w.labelKey == PosKeys.finish,
    ));
    await tester.pumpAndSettle();
    expect(flow.submissions, 1);
    expect(c.lastReceipt?['uuid'], uuid);
    expect(c.basket!.uuid, isNot(uuid));
    expect(c.basket!.lines, isEmpty);
    expect(find.byType(PosPayment), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('retry after failed F4 save prepares details without posting', (
    tester,
  ) async {
    final flow = CashierCheckoutHarness()..failSave = true;
    final c = cashierController(checkout: flow);
    await _sale(tester, c);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();
    expect(c.notice, isNotNull);
    expect(flow.previews, 0);
    expect(flow.submissions, 0);

    flow.failSave = false;
    await tester.tap(find.byWidgetPredicate(
      (w) => w is AppButton && w.labelKey == PosKeys.retry,
    ));
    await tester.pumpAndSettle();
    expect(find.byType(PosPayment), findsOneWidget);
    expect(flow.previews, 1);
    expect(flow.submissions, 0);
    expect(tester.takeException(), isNull);
  });

  test('saved number follows its tab but edited totals are invalidated', () async {
    final c = cashierController(checkout: CashierCheckoutHarness());
    final uuid = c.basket!.uuid;
    await c.save();
    expect(c.draft?['total_amount'], '50.00');
    expect(c.basket!.invoiceNumber, 'DRAFT-500');
    await c.quantity(0, Decimal.one);
    expect(c.draft, isNull);
    expect(c.basket!.invoiceNumber, 'DRAFT-500');
    await c.addBasketTab();
    expect(c.basket!.invoiceNumber, isNull);
    await c.switchBasketTab(0);
    expect(c.basket!.uuid, uuid);
    expect(c.basket!.invoiceNumber, 'DRAFT-500');
    expect(c.draft, isNull);
  });

  testWidgets('F4 never posts a preview with an outstanding balance', (
    tester,
  ) async {
    final flow = CashierCheckoutHarness()..remaining = '0.01';
    final c = cashierController(checkout: flow);
    await _sale(tester, c);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();
    expect(flow.previews, 1);
    expect(flow.submissions, 0);
    expect(c.notice, PosKeys.quickCashFailed);
    expect(find.byType(PosPayment), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
