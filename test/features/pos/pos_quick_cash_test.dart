import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_sale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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
    await _sale(tester, controller);

    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();

    expect(checkout.previews, 1);
    expect(checkout.submissions, 1);
    expect(controller.basket?.receipt?['status'], 'POSTED');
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
    final checkout = CashierCheckoutHarness();
    final controller = cashierController(checkout: checkout);
    await _sale(tester, controller);

    await Future.wait([
      tester.sendKeyEvent(LogicalKeyboardKey.f4),
      tester.sendKeyEvent(LogicalKeyboardKey.f4),
    ]);
    await tester.pumpAndSettle();

    expect(checkout.submissions, 1);
    expect(tester.takeException(), isNull);
  });
}
