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

  testWidgets(
    'amount input keeps the surrounding form currency and submit action',
    (tester) async {
      final controller = TextEditingController(text: '152.50');
      addTearDown(controller.dispose);
      String? entered;
      var submits = 0;
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppMoneyInput.amount(
              controller: controller,
              amountLabel: MoneyKeys.book,
              onAmountChanged: (value) => entered = value,
              onSubmitted: () => submits++,
            ),
          ),
        ),
      );
      expect(find.byType(CoreEntityPickerField<int>), findsNothing);
      expect(find.byType(AppMoneyText), findsNothing);
      expect(controller.text, '152.50');
      await tester.enterText(find.byType(EditableText), '155.25');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(entered, '155.25');
      expect(submits, 1);
    },
  );

  testWidgets('currency selection preserves amount and base hides quote', (
    tester,
  ) async {
    final controller = TextEditingController(text: '1550');
    addTearDown(controller.dispose);
    var selected = 2;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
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
                  equivalentCurrency: const CurrencyDisplay(
                    currencyId: 1,
                    decimalPlaces: 2,
                    label: 'USD',
                  ),
                  source: 'Approved',
                ),
              );
            },
          ),
        ),
      ),
    );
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

  testWidgets('secondary mode consumes tap without opening parent row', (
    tester,
  ) async {
    var opens = 0;
    final primary = Money.parse('10', 1);
    final secondary = AppMoneySecondary(
      money: Money.parse('1520', 2),
      currency: const CurrencyDisplay(
        currencyId: 2,
        decimalPlaces: 0,
        label: 'SYP',
      ),
      rateSource: 'Approved',
    );
    const currency = CurrencyDisplay(
      currencyId: 1,
      decimalPlaces: 2,
      label: 'USD',
    );
    Future<void> pump(AppMoneyDisplayMode mode) => tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: InkWell(
            onTap: () => opens++,
            child: AppMoneyText(
              money: primary,
              currency: currency,
              secondary: secondary,
              displayMode: mode,
            ),
          ),
        ),
      ),
    );
    await pump(AppMoneyDisplayMode.primaryOnly);
    expect(find.byType(Tooltip), findsNothing);
    expect(find.textContaining('1,520'), findsNothing);
    await pump(AppMoneyDisplayMode.primaryWithTooltip);
    await tester.tap(find.textContaining('10.00'));
    await tester.pumpAndSettle();
    expect(opens, 0);
    expect(find.textContaining('1,520'), findsOneWidget);
    await pump(AppMoneyDisplayMode.both);
    await tester.pumpAndSettle();
    expect(find.textContaining('1,520'), findsOneWidget);
    expect(primary.toPlainString(), '10');
  });

  test('approximation rounds only display and retains original amount', () {
    final money = Money.parse('10.1974', 1);
    final text = AppMoneyText.format(
      money,
      currency: const CurrencyDisplay(
        currencyId: 1,
        decimalPlaces: 2,
        label: 'USD',
      ),
      approximate: true,
    );
    expect(text, startsWith('≈ '));
    expect(text, contains('10.20'));
    expect(money.toPlainString(), '10.1974');
  });
}
