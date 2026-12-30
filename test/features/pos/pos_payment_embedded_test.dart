import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment_keypad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('embedded payment keeps the shared fields and dismiss callback', (
    tester,
  ) async {
    final c = cashierController();
    addTearDown(c.close);
    var dismissed = false;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            height: 900,
            child: PosPayment(
              controller: c,
              accounts: const [
                PosPaymentAccount(
                  accountId: 20,
                  currencyId: 3,
                  accountName: 'Till',
                  accountType: 'CASH',
                ),
              ],
              draft: const {
                'currency_id': 3,
                'total_amount': '25',
                'tax': '0',
                'rounding_amount': '0',
              },
              onDismiss: () => dismissed = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PosPaymentKeypad), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    final cancel = find.byWidgetPredicate(
      (widget) => widget is AppButton && widget.labelKey == PosKeys.cancel,
    );
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(dismissed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
