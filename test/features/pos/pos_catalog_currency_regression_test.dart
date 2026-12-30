import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_preferences.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_product_tile.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_sale.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_widgets.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

Finder _button(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);
Finder _accountField() => find.byWidgetPredicate(
  (widget) => widget is PosPicker<int> && widget.label == PosKeys.account,
);
const _currencyButton = ValueKey('pos.invoice.currency');

Future<void> _show(WidgetTester tester, Widget child) async {
  setScreenSize(tester, const Size(1280, 1000));
  await tester.pumpWidget(
    buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('directory and two view modes persist per cashier', (
    tester,
  ) async {
    final c = cashierController();
    final focus = FocusNode();
    addTearDown(c.close);
    addTearDown(focus.dispose);
    final old = PosCatalogPreferences(c)..view = PosCatalogView.compact;
    await old.save();
    Widget catalog() => PosCatalog(
      controller: c,
      focus: focus,
      onAdded: () {},
    );
    final toggle = find.byKey(const ValueKey('pos.categories.toggle'));
    final products = find.byKey(const ValueKey('pos.products'));
    final directory = find.byKey(const ValueKey('pos.category.search'));
    final strips = find.byKey(const ValueKey('pos.product.strip'));
    final cards = find.byKey(const ValueKey('pos.view.images'));
    final list = find.byKey(const ValueKey('pos.view.list'));
    await _show(tester, catalog());
    expect(directory, findsOneWidget);
    expect(find.byKey(const ValueKey('pos.view.compact')), findsNothing);
    expect(tester.widget<AppIconButton>(cards).variant, AppButtonVariant.primary);
    final width = tester.getSize(products).width;
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.getSize(products).width, greaterThan(width));
    expect(directory, findsNothing);
    expect(find.text('Clothing'), findsOneWidget);
    await tester.tap(list);
    await tester.pumpAndSettle();
    expect(strips, findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    await _show(tester, catalog());
    expect(strips, findsWidgets);
    expect(tester.widget<AppIconButton>(list).variant, AppButtonVariant.primary);
    expect(directory, findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(directory, findsOneWidget);
    await tester.tap(cards);
    await tester.pumpAndSettle();
    expect(strips, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('category search is separate from scan and pinning survives resize', (
    tester,
  ) async {
    final c = cashierController();
    final focus = FocusNode();
    addTearDown(c.close);
    addTearDown(focus.dispose);
    await _show(
      tester,
      PosCatalog(controller: c, focus: focus, onAdded: () {}),
    );
    final search = find.byKey(const ValueKey('pos.category.search'));
    final input = find.descendant(
      of: search,
      matching: find.byType(EditableText),
    );
    expect(search, findsOneWidget);
    await tester.enterText(input, 'aCC');
    await tester.pumpAndSettle();
    expect(find.text('Clothing'), findsNothing);
    expect(find.text('Accessories'), findsOneWidget);
    expect(find.text('Item 10'), findsOneWidget);
    expect(focus.hasFocus, isFalse);

    Finder action(PosKeys key) => find.byWidgetPredicate(
      (widget) => widget is AppIconButton && widget.tooltipKey == key,
    );
    await tester.tap(action(PosKeys.pinCategory));
    await tester.pumpAndSettle();
    await tester.tap(find.text(PosKeys.pinCategory.en));
    await tester.pumpAndSettle();
    expect(action(PosKeys.unpinCategory), findsOneWidget);
    await tester.tap(_button(PosKeys.all));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Accessories')).dy,
      lessThan(tester.getCenter(find.text('Clothing')).dy),
    );
    tester.view.physicalSize = const Size(520, 900);
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    expect(find.text('Accessories'), findsOneWidget);
    final toggle = find.byKey(const ValueKey('pos.categories.toggle'));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(search, findsOneWidget);
    expect(action(PosKeys.unpinCategory), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    tester.view.physicalSize = const Size(1280, 1000);
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(search, findsOneWidget);
    expect(action(PosKeys.unpinCategory), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'catalog shows all published stock and recovers from empty filters',
    (tester) async {
      final c = cashierController(catalogHasUnavailable: true);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await _show(
        tester,
        PosCatalog(controller: c, focus: focus, onAdded: () {}),
      );
      expect(find.text('Item 10'), findsOneWidget);
      expect(find.text('Item 11'), findsOneWidget);
      await tester.tap(_button(PosKeys.available));
      await tester.pumpAndSettle();
      expect(find.text('Item 10'), findsOneWidget);
      expect(find.text('Item 11'), findsNothing);
      await tester.tap(find.text('Accessories'));
      await tester.pumpAndSettle();
      expect(find.text('Item 10'), findsNothing);
      await tester.tap(_button(PosKeys.showAllProducts));
      await tester.pumpAndSettle();
      expect(find.text('Item 10'), findsOneWidget);
      expect(find.text('Item 11'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'visible invoice currency drives catalog and survives new basket',
    (tester) async {
      final c = cashierController(lineCount: 0, secondCurrency: true);
      final uuid = c.basket!.uuid;
      await _show(
        tester,
        BlocBuilder<PosController, int>(
          bloc: c,
          builder: (_, _) => PosSale(
            controller: c,
            scanService: FakeScanService(),
            onExit: () {},
            onClose: () {},
          ),
        ),
      );
      final anchor = find.byKey(_currencyButton);
      expect(tester.widget<AppButton>(anchor).rawLabel, 'BASE');
      expect(
        tester
            .widgetList<PosCatalogProductTile>(
              find.byType(PosCatalogProductTile),
            )
            .first
            .item.priceMin,
        Decimal.parse('12.50'),
      );
      await tester.tap(anchor);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ALT'));
      await tester.pumpAndSettle();
      expect(c.basket!.currency, 4);
      expect(c.basket!.uuid, uuid);
      expect(tester.widget<AppButton>(anchor).rawLabel, 'ALT');
      expect(
        tester
            .widgetList<PosCatalogProductTile>(
              find.byType(PosCatalogProductTile),
            )
            .first
            .item.priceMin,
        Decimal.parse('25.00'),
      );
      await c.newSale();
      await tester.pumpAndSettle();
      expect(c.basket!.currency, 4);
      expect(c.basket!.uuid, isNot(uuid));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'payment prioritizes invoice cash and never relabels a foreign amount',
    (tester) async {
      final c = cashierController(lineCount: 0, secondCurrency: true);
      c.basket = c.basket!.change(currency: 4);
      await _show(
        tester,
        PosPayment(
          controller: c,
          accounts: const [
            PosPaymentAccount(
              accountId: 20,
              accountType: 'CASH',
              accountName: 'Base cash',
              currencyId: 3,
            ),
            PosPaymentAccount(
              accountId: 21,
              accountType: 'BANK',
              accountName: 'Alternate bank',
              currencyId: 4,
            ),
            PosPaymentAccount(
              accountId: 22,
              accountType: 'CASH',
              accountName: 'Alternate cash',
              currencyId: 4,
            ),
          ],
          draft: const {
            'currency_id': 4,
            'total_amount': '25',
            'tax': '0',
            'rounding_amount': '0',
          },
        ),
      );
      final picker = tester.widget<PosPicker<int>>(_accountField().first);
      expect(picker.selected, 22);
      expect(picker.options.map((o) => o.value), [22, 21, 20]);
      expect(
        tester
            .widget<AppMoneyInput>(find.byType(AppMoneyInput).first)
            .controller
            .text,
        '25',
      );
      picker.onChanged(20);
      await tester.pumpAndSettle();
      expect(tester.widget<PosPicker<int>>(_accountField().first).selected, 20);
      expect(
        tester
            .widget<AppMoneyInput>(find.byType(AppMoneyInput).first)
            .controller
            .text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
