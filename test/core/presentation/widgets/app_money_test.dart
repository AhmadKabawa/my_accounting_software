import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/money_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('currency selection preserves amount and base hides quote', (tester) async {
    final controller = TextEditingController(text: '1550');
    addTearDown(controller.dispose);
    var selected = 2;
    await tester.pumpWidget(buildTestApp(
      home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
        return AppMoneyInput(
          controller: controller,
          amountLabel: MoneyKeys.book,
          currencyLabel: MoneyKeys.buy,
          currencies: const [
            AppEntityOption(value: 1, label: 'USD'),
            AppEntityOption(value: 2, label: 'SYP'),
          ],
          currencyId: selected,
          baseCurrencyId: 1,
          onCurrencyChanged: (id) => setState(() => selected = id),
          quote: AppMoneyQuote(
            side: MoneyKeys.book,
            quoteText: '152',
            equivalent: Money.parse('10.1974', 1),
            equivalentCurrency: const CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD'),
            source: 'Approved',
          ),
        );
      })),
    ));
    expect(find.byType(AppMoneyText), findsOneWidget);
    final picker = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    picker.onChanged([1]);
    await tester.pumpAndSettle();
    expect(controller.text, '1550');
    expect(find.byType(AppMoneyText), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('approximation rounds only display and retains original amount', () {
    final money = Money.parse('10.1974', 1);
    final text = AppMoneyText.format(
      money,
      currency: const CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD'),
      approximate: true,
    );
    expect(text, startsWith('≈ '));
    expect(text, contains('10.20'));
    expect(money.toPlainString(), '10.1974');
  });
}
