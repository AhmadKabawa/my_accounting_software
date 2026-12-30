import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_workspace_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_cart.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_customer.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_line_editor.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_sale.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_open.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_widgets.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

Future<void> _sale(
  WidgetTester tester,
  PosController controller, {
  VoidCallback? onExit,
}) async {
  setScreenSize(tester, const Size(1600, 1000));
  await tester.pumpWidget(
    buildTestApp(
      direction: TextDirection.ltr,
      home: BlocBuilder<PosController, int>(
        bloc: controller,
        builder: (_, _) => PosSale(
          controller: controller,
          scanService: FakeScanService(),
          onExit: onExit ?? () {},
          onClose: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _button(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('cashier can reject then resume at the held draft price', (
    tester,
  ) async {
    final controller = cashierController(hasHeldDraft: true, lineCount: 0);
    final original = controller.basket;
    await _sale(tester, controller);
    await tester.tap(find.byKey(const ValueKey('pos.held')));
    await tester.pumpAndSettle();
    expect(find.text('DRAFT-702'), findsOneWidget);
    await tester.tap(_button(PosKeys.resume));
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.priceChanged.en), findsOneWidget);
    expect(find.text('Held coffee'), findsOneWidget);
    expect(find.text(PosKeys.oldPrice.en), findsOneWidget);
    expect(find.text(PosKeys.newPrice.en), findsOneWidget);

    final warning = find.ancestor(
      of: find.text(PosKeys.priceChanged.en),
      matching: find.byType(AlertDialog),
    );
    await tester.tap(
      find.descendant(of: warning, matching: _button(PosKeys.cancel)),
    );
    await tester.pumpAndSettle();
    expect(controller.basket, same(original));
    await tester.tap(_button(PosKeys.resume));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: warning, matching: _button(PosKeys.resume)),
    );
    await tester.pumpAndSettle();

    expect(controller.basket!.uuid, 'held-test-draft');
    expect(controller.basket!.lines.single.variant.price!.amount,
        Decimal.parse('12.50'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a warning cannot resume a draft into a different shift', (
    tester,
  ) async {
    final controller = cashierController(hasHeldDraft: true, lineCount: 0);
    final original = controller.basket;
    await _sale(tester, controller);
    await tester.tap(find.byKey(const ValueKey('pos.held')));
    await tester.pumpAndSettle();
    await tester.tap(_button(PosKeys.resume));
    await tester.pumpAndSettle();

    controller
      ..shift = PosShiftSession({...controller.shift!.json, 'id': 8})
      ..changed();
    await tester.pumpAndSettle();
    final warning = find.ancestor(
      of: find.text(PosKeys.priceChanged.en),
      matching: find.byType(AlertDialog),
    );
    await tester.tap(
      find.descendant(of: warning, matching: _button(PosKeys.resume)),
    );
    await tester.pumpAndSettle();

    expect(controller.basket, same(original));
    expect(controller.notice, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shift selection separates terminals and opening balances', (
    tester,
  ) async {
    final controller = cashierController();
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: PosShiftOpen(controller: controller, onClose: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_button(PosKeys.open), findsOneWidget);
    expect(find.text(PosKeys.chooseTerminal.en), findsOneWidget);
    expect(find.text('Till'), findsOneWidget);
    expect(find.text(PosKeys.openingBalances.en), findsOneWidget);
    expect(find.text('BASE'), findsOneWidget);
    expect(find.byType(AppCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'POS notice updates inside an open dialog without parent rebuild',
    (tester) async {
      final controller = cashierController();
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      AlertDialog(content: PosNotice(controller: controller)),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      controller.notice = PosKeys.error;
      controller.changed();
      await tester.pumpAndSettle();
      expect(find.text(PosKeys.error.en), findsOneWidget);
      controller.notice = null;
      controller.changed();
      await tester.pumpAndSettle();
      expect(find.text(PosKeys.error.en), findsNothing);
    },
  );

  testWidgets('Escape on sale does not exit or discard the basket', (
    tester,
  ) async {
    final controller = cashierController();
    var exits = 0;
    await _sale(tester, controller, onExit: () => exits++);
    try {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(exits, 0);
      expect(controller.basket!.lines, hasLength(2));
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('editing search never invokes Delete or numpad cart shortcuts', (
    tester,
  ) async {
    final controller = cashierController();
    await _sale(tester, controller);
    try {
      final search = find
          .descendant(
            of: find.byType(AppScanInput),
            matching: find.byType(EditableText),
          )
          .first;
      await tester.enterText(search, 'ABC');
      final field = tester.widget<EditableText>(search);
      expect(field.focusNode.hasFocus, isTrue);
      for (final key in [
        LogicalKeyboardKey.numpadAdd,
        LogicalKeyboardKey.numpadSubtract,
        LogicalKeyboardKey.delete,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pump();
        expect(controller.basket!.lines, hasLength(2));
        expect(controller.basket!.lines.first.quantity, Decimal.fromInt(2));
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('repeat scan selects the earlier changed line, not the last', (
    tester,
  ) async {
    final controller = cashierController();
    await _sale(tester, controller);
    try {
      final scan = tester.widget<AppScanInput>(find.byType(AppScanInput));
      scan.onScan(
        ScanEvent(
          raw: 'SKU-10',
          value: 'SKU-10',
          source: ScanSourceKind.keyboardWedge,
          at: DateTime.now(),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(controller.basket!.lines.first.quantity, Decimal.fromInt(3));
      expect(tester.widget<PosCart>(find.byType(PosCart)).selected, 0);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('amount dialog controller survives route exit animation', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await posAmountDialog(context, PosKeys.quantity, '2');
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final editing = tester
        .widget<EditableText>(find.byType(EditableText))
        .controller;
    await tester.tap(_button(PosKeys.confirm));
    await tester.pump();
    // The outgoing route is still mounted and its EditableText owns a
    // listener. The controller must not be disposed at Navigator.pop.
    expect(find.byType(EditableText), findsOneWidget);
    void listener() {}
    expect(() => editing.addListener(listener), returnsNormally);
    editing.removeListener(listener);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(result, '2');
  });

  testWidgets('quantity entry is not a money field', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => posAmountDialog(context, PosKeys.quantity, '2'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppMoneyInput), findsNothing);
    expect(find.byType(EditableText), findsOneWidget);
  });

  testWidgets('customer search displays selectable matching rows directly', (
    tester,
  ) async {
    final controller = cashierController();
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPosCustomer(context, controller),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Alice Example'), findsOneWidget);
    expect(find.byType(PosPicker<int>), findsNothing);
  });

  testWidgets('short desktop sale keeps Pay visible with no overflow', (
    tester,
  ) async {
    final controller = cashierController();
    setScreenSize(tester, const Size(1280, 720));
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.rtl,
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
    expect(_button(PosKeys.pay), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('compact invoice shows units and F2 restores catalog search', (
    tester,
  ) async {
    final c = cashierController();
    addTearDown(c.close);
    await _sale(tester, c);
    tester.view.physicalSize = const Size(390, 850);
    await tester.pumpAndSettle();
    final search = find.descendant(
      of: find.byType(AppScanInput),
      matching: find.byType(EditableText),
    ).first;
    await tester.enterText(search, 'Item');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    final invoice = find.byKey(const ValueKey('pos.invoice.open'));
    final label = tester.widget<AppButton>(invoice).rawLabel!;
    expect(label, contains('Invoice · 4'));
    expect(label, contains('50'));
    await tester.tap(invoice);
    await tester.pumpAndSettle();
    expect(_button(PosKeys.pay).hitTestable(), findsOneWidget);
    expect(find.byType(AppScanInput), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(search);
    expect(field.controller.text, 'Item');
    expect(field.focusNode.hasFocus, isTrue);
    expect(invoice.hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('new invoice keeps the current basket in a separate tab', (
    tester,
  ) async {
    final c = cashierController(hasHeldDraft: true);
    addTearDown(c.close);
    await _sale(tester, c);
    final current = c.basket!;
    expect(find.text('Held · 1'), findsOneWidget);
    await tester.tap(find.text(PosWorkspaceKeys.newInvoice.en));
    await tester.pumpAndSettle();
    expect(c.activeBasketTab, 1);
    expect(c.basket!.lines, isEmpty);
    expect(c.basketTabs.first.uuid, current.uuid);
    await tester.tap(find.text('Basket 1 (2)'));
    await tester.pumpAndSettle();
    expect(c.basket!.uuid, current.uuid);
    expect(c.basket!.lines, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('multiple basket tabs keep items independent', () async {
    final controller = cashierController();
    expect(controller.basket!.lines, hasLength(2));
    await controller.addBasketTab();
    expect(controller.basketTabs, hasLength(2));
    expect(controller.activeBasketTab, 1);
    expect(controller.basket!.lines, isEmpty);
    await controller.switchBasketTab(0);
    expect(controller.activeBasketTab, 0);
    expect(controller.basket!.lines, hasLength(2));
    await controller.closeBasketTab(1);
    expect(controller.basketTabs, hasLength(1));
  });

  for (final switchTab in [false, true]) {
    final change = switchTab ? 'changing tabs' : 'merging variants';
    testWidgets('stale quantity confirmation is ignored after $change', (
      tester,
    ) async {
      final c = cashierController();
      await _sale(tester, c);
      await tester.tap(find.byKey(const ValueKey('pos.quantity.0')));
      await tester.pumpAndSettle();
      final editor = find.byType(PosLineEditor);
      final input = find.descendant(
        of: editor,
        matching: find.byType(EditableText),
      );
      await tester.enterText(input, '9');
      final confirm = tester.widget<AppIconButton>(find.descendant(
        of: editor,
        matching: find.byWidgetPredicate(
          (w) => w is AppIconButton && w.tooltipKey == PosKeys.confirm,
        ),
      )).onPressed!;
      final replacement = c.basket!.lines.last.variant;
      if (switchTab) {
        await c.addBasketTab();
        await c.add(replacement);
      } else {
        await c.replaceVariant(0, replacement);
      }
      // Replay the old callback before the next frame disposes the editor.
      confirm();
      await tester.pumpAndSettle();
      expect(c.basket!.lines.single.variant.id, replacement.id);
      expect(c.basket!.lines.single.quantity, Decimal.fromInt(switchTab ? 1 : 4));
      expect(editor, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
