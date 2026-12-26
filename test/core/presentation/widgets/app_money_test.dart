import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/money_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'lists batch repeated amounts and preserve the original balance',
    (tester) async {
      final money = Money.parse('10', 1);
      const usd = CurrencyDisplay(
        currencyId: 1,
        decimalPlaces: 2,
        label: 'USD',
      );
      const syp = CurrencyDisplay(
        currencyId: 2,
        decimalPlaces: 0,
        label: 'SYP',
      );
      var requests = 0;
      Future<AppMoneyBatchAmounts> load(
        List<Money> amounts,
        List<int> targets,
        AppMoneyBatchKind kind,
        int? branchId,
      ) async {
        requests++;
        expect(amounts, [money]);
        expect(targets, [2, 1]);
        expect(kind, AppMoneyBatchKind.book);
        expect(branchId, 8);
        return {
          money: {
            2: AppMoneySecondary(money: Money.parse('1520', 2), currency: syp),
          },
        };
      }

      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppMoneyDisplayPreferences(
              preferences: (
                branchId: 8,
                primary: 2,
                secondary: 1,
                mode: AppMoneyDisplayMode.both,
              ),
              load: load,
              child: AppMoneyDisplayBatch(
                amounts: [money, money],
                kind: AppMoneyBatchKind.book,
                child: Column(
                  children: [
                    AppBatchedMoneyText(money: money, currency: usd),
                    AppBatchedMoneyText(
                      money: money,
                      currency: usd,
                      keepNative: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests, 1);
      expect(find.textContaining(RegExp(r'≈.*1,520.*SYP')), findsNWidgets(2));
      expect(find.textContaining(RegExp(r'≈.*10.00.*USD')), findsNothing);
      final first = tester.widget<AppMoneyText>(
        find.byType(AppMoneyText).first,
      );
      expect(first.money.currencyId, 2);
      final outerBalances = tester.widgetList<AppMoneyText>(
        find.byWidgetPredicate(
          (widget) => widget is AppMoneyText && widget.secondary != null,
        ),
      );
      expect(outerBalances.last.money, money);
    },
  );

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

  testWidgets(
    'a saved equivalent never uses the live quote for the same amount',
    (tester) async {
      final money = Money.parse('10', 1);
      const usd = CurrencyDisplay(
        currencyId: 1,
        decimalPlaces: 2,
        label: 'USD',
      );
      const syp = CurrencyDisplay(
        currencyId: 2,
        decimalPlaces: 0,
        label: 'SYP',
      );
      final saved = Money.parse('900', 2);
      final live = Money.parse('1200', 2);
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppMoneyDisplayPreferences(
              preferences: (
                branchId: 8,
                primary: 2,
                secondary: null,
                mode: AppMoneyDisplayMode.both,
              ),
              load: (_, _, _, _) async => {
                money: {2: AppMoneySecondary(money: live, currency: syp)},
              },
              child: AppMoneyDisplayBatch(
                amounts: [money],
                kind: AppMoneyBatchKind.book,
                child: Column(
                  children: [
                    AppBatchedMoneyText(money: money, currency: usd),
                    AppBatchedMoneyText.resolved(
                      money: money,
                      currency: usd,
                      equivalents: {
                        2: AppMoneySecondary(
                          money: saved,
                          currency: syp,
                          approximate: false,
                        ),
                      },
                    ),
                    AppBatchedMoneyText.resolved(money: money, currency: usd),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final display = tester.widgetList<AppMoneyText>(
        find.byType(AppMoneyText),
      );
      expect(
        display.where((item) => item.secondary?.money == saved),
        hasLength(1),
      );
      expect(display.where((item) => item.money == live), hasLength(1));
      expect(display.last.money, money);
    },
  );
  testWidgets('a resolved detail amount uses the supplied typography role', (
    tester,
  ) async {
    final money = Money.parse('10', 1);
    const currency = CurrencyDisplay(
      currencyId: 1,
      decimalPlaces: 2,
      label: 'USD',
    );
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppBatchedMoneyText.resolved(
            money: money,
            currency: currency,
            textType: AppTextType.amountKpi,
          ),
        ),
      ),
    );
    final amount = tester.widget<AppText>(find.byType(AppText));
    expect(amount.type, AppTextType.amountKpi);
  });
}
