import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_close.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_customer.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_held.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_reconciliations.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

Finder _button(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

Finder _field(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppTextField && widget.labelKey == key,
);

Future<void> _dialog(WidgetTester tester, Widget child) async {
  setScreenSize(tester, const Size(1280, 1000));
  await tester.pumpWidget(
    buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectAlive(TextEditingController editing) {
  void listener() {}
  expect(() => editing.addListener(listener), returnsNormally);
  editing.removeListener(listener);
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
          'held price warning fits $width $direction $brightness',
          (tester) async {
            final locale = Locale(direction == TextDirection.rtl ? 'ar' : 'en');
            useTranslations(locale);
            setScreenSize(tester, Size(width, 800));
            final priceMissing = brightness == Brightness.dark;
            final controller = cashierController(
              hasHeldDraft: true,
              heldCurrentPriceMissing: priceMissing,
              lineCount: 0,
            );
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: direction,
                theme: brightness == Brightness.dark
                    ? AppTheme.dark()
                    : AppTheme.light(),
                home: Scaffold(body: PosHeld(controller: controller)),
              ),
            );
            await tester.pumpAndSettle();
            await tester.ensureVisible(_button(PosKeys.resume));
            await tester.tap(_button(PosKeys.resume));
            await tester.pumpAndSettle();

            expect(find.text('Held coffee'), findsOneWidget);
            final newPrice = direction == TextDirection.rtl
                ? PosKeys.newPrice.ar
                : PosKeys.newPrice.en;
            final noPrice = direction == TextDirection.rtl
                ? PosKeys.noPrice.ar
                : PosKeys.noPrice.en;
            expect(find.text(newPrice), findsOneWidget);
            expect(find.text(noPrice), priceMissing ? findsOneWidget : findsNothing);
            expect(_button(PosKeys.refreshPrices), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets(
    'catalog has independent categories and no color or size filters',
    (tester) async {
      final controller = cashierController();
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await _dialog(
        tester,
        PosCatalog(controller: controller, focus: focus, onAdded: () {}),
      );
      expect(find.text('Clothing'), findsOneWidget);
      expect(find.text('Accessories'), findsOneWidget);
      expect(find.text('Item 10'), findsOneWidget);
      await tester.tap(find.text('Accessories'));
      await tester.pumpAndSettle();
      expect(find.text('Clothing'), findsOneWidget);
      for (final section in ['pos.category.2', 'pos.products']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey(section)),
            matching: find.text('Accessories'),
          ),
          findsOneWidget,
        );
      }
      expect(find.text('Item 10'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is PosPicker<String> &&
              (widget.label == PosKeys.color || widget.label == PosKeys.size),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('closing a partial sale explains that a customer is required', (
    tester,
  ) async {
    final controller = cashierController();
    await _dialog(
      tester,
      PosPayment(
        controller: controller,
        accounts: const [],
        draft: const {
          'currency_id': 3,
          'total_amount': '25',
          'tax': '0',
          'rounding_amount': '0',
        },
      ),
    );
    await tester.tap(_button(PosKeys.preview));
    await tester.pumpAndSettle();
    expect(
      find.text('Select a customer for a credit or partial sale.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'credit confirmation explains the missing due date in the dialog',
    (tester) async {
      final controller = cashierController();
      controller.basket = controller.basket!.change(
        customerId: 6,
        customerName: 'Alice Example',
      );
      await _dialog(
        tester,
        PosPayment(
          controller: controller,
          accounts: const [],
          draft: const {
            'currency_id': 3,
            'total_amount': '25',
            'tax': '0',
            'rounding_amount': '0',
          },
        ),
      );
      await tester.tap(_button(PosKeys.preview));
      await tester.pumpAndSettle();
      await tester.tap(_button(PosKeys.finish));
      await tester.pump();
      expect(
        find.text('Choose a due date before completing a credit sale.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('shift close explains why a cash difference needs a reason', (
    tester,
  ) async {
    final controller = cashierController();
    await _dialog(tester, PosClose(controller: controller, session: 7));
    await tester.enterText(find.byType(EditableText).first, '5');
    await tester.tap(_button(PosKeys.preview));
    await tester.pumpAndSettle();
    await tester.tap(_button(PosKeys.close));
    await tester.pump();
    expect(
      find.text('Enter a reason for each cash difference.'),
      findsOneWidget,
    );
  });

  testWidgets('quick-customer text controllers survive closing animation', (
    tester,
  ) async {
    final controller = cashierController(quickAdd: true);
    await _dialog(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showPosCustomer(context, controller),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(_button(PosKeys.quickCustomer));
    await tester.pumpAndSettle();
    final name = tester
        .widget<AppTextField>(_field(PosKeys.customerName))
        .controller;
    final phone = tester.widget<AppTextField>(_field(PosKeys.phone)).controller;
    await tester.tap(_button(PosKeys.cancel).last);
    await tester.pump();
    _expectAlive(name);
    _expectAlive(phone);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reversal reason controller survives closing animation', (
    tester,
  ) async {
    final controller = cashierController();
    await _dialog(tester, PosReconciliations(controller: controller));
    await tester.tap(_button(PosKeys.reverse));
    await tester.pumpAndSettle();
    final reason = tester
        .widget<AppTextField>(_field(PosKeys.reverseReason))
        .controller;
    await tester.tap(_button(PosKeys.cancel).last);
    await tester.pump();
    _expectAlive(reason);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reconciliation hides raw status code and ISO date', (
    tester,
  ) async {
    final controller = cashierController();
    await _dialog(tester, PosReconciliations(controller: controller));
    expect(find.textContaining('POSTED'), findsNothing);
    expect(find.textContaining('2026-12-26T'), findsNothing);
  });

  testWidgets('desktop payment separates tender fields and keypad columns', (
    tester,
  ) async {
    final controller = cashierController();
    await _dialog(
      tester,
      PosPayment(
        controller: controller,
        accounts: const [
          PosPaymentAccount(
            accountId: 20,
            accountType: 'CASH',
            accountName: 'Cash',
            currencyId: 3,
          ),
        ],
        draft: const {
          'currency_id': 3,
          'total_amount': '25',
          'tax': '0',
          'rounding_amount': '0',
        },
      ),
    );

    final twoColumnTender = find.byWidgetPredicate(
      (widget) =>
          widget is Row &&
          widget.children.length == 3 &&
          widget.children.first is Expanded &&
          widget.children[1] is SizedBox &&
          widget.children.last is Expanded,
    );
    expect(twoColumnTender, findsOneWidget);
    expect(
      find.descendant(
        of: twoColumnTender,
        matching: find.byType(AppMoneyInput),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
