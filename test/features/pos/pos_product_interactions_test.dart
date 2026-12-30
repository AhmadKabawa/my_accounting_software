import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_final_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_cart.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_product_tile.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_preferences.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_variant_dialog.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('colour filters exact choices and preserves unavailable rows', (
    tester,
  ) async {
    final c = cashierController(lineCount: 0);
    addTearDown(c.close);
    int? chosen;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              PosKeys.select,
              onPressed: () async {
                chosen = await showDialog<int>(
                  context: context,
                  builder: (_) => PosVariantPicker(
                    controller: c,
                    title: 'Shirt',
                    rows: [
                      for (final id in [1, 2, 3, 4])
                        PosProductVariant({
                          'variant_id': id,
                          'color': id == 1 ? 'Blue' : 'Red',
                          'size': 'M',
                          'barcode': 'SKU-$id',
                          'price': id == 3 ? null : '12',
                          'available': id == 2 ? '0' : '5',
                        }),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(PosKeys.select.en));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Red'));
    await tester.pumpAndSettle();
    expect(find.textContaining('SKU-1'), findsNothing);
    expect(find.text(PosKeys.noPrice.en), findsOneWidget);
    expect(find.text(PosKeys.soldOutHere.en), findsOneWidget);
    expect(find.text(PosKeys.otherBranches.en), findsNothing);
    final buttons = tester.widgetList<AppButton>(find.byType(AppButton));
    expect(
      buttons.where((b) => b.labelKey == PosKeys.addItem && b.onPressed == null),
      hasLength(2),
    );
    final target = find.textContaining('SKU-4');
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(chosen, 4);
  });

  testWidgets('basket steps preserve the minimum and expose variant edits', (
    tester,
  ) async {
    final c = cashierController(lineCount: 1);
    addTearDown(c.close);
    int? edited;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BlocBuilder<PosController, int>(
            bloc: c,
            builder: (_, _) => PosCart(
              controller: c,
              selected: 0,
              onSelected: (_) {},
              onQuantity: (_) {},
              onDiscount: (_) {},
              onStock: (_) {},
              onRemove: c.remove,
              onVariant: (index) => edited = index,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder action(PosKeys key) => find.byWidgetPredicate(
      (w) => w is AppIconButton && w.tooltipKey == key,
    );
    await tester.tap(action(PosKeys.decreaseQty));
    await tester.pumpAndSettle();
    expect(c.basket!.lines.single.quantity, Decimal.one);
    expect(
      tester.widget<AppIconButton>(action(PosKeys.decreaseQty)).onPressed,
      isNull,
    );
    await tester.tap(action(PosKeys.increaseQty));
    await tester.pumpAndSettle();
    expect(c.basket!.lines.single.quantity, Decimal.fromInt(2));
    await tester.tap(find.textContaining('SKU-10'));
    expect(edited, 0);
    await tester.tap(action(PosKeys.delete));
    await tester.pumpAndSettle();
    expect(c.basket!.lines, isEmpty);
    await c.undo();
    expect(c.basket!.lines.single.variant.id, 10);
  });

  for (final view in PosCatalogView.values) {
    testWidgets('RTL $view keeps size positions across colours and adds once', (
      tester,
    ) async {
      useTranslations(const Locale('ar'));
      setScreenSize(tester, const Size(360, 800));
      final c = cashierController(lineCount: 0, options: true);
      addTearDown(c.close);
      var adds = 0;
      await tester.pumpWidget(
        buildTestApp(
          locale: const Locale('ar'),
          textScale: 1.5,
          home: Scaffold(
            body: ListView(
              children: [
                PosCatalogProductTile(
                  controller: c,
                  view: view,
                  item: PosCatalogProduct({
                    'product_id': 10,
                    'name': 'قميص قطني طويل الأكمام',
                    'variant_count': 2,
                    'price_min': '12.50',
                    'available': '100',
                  }),
                  favorite: false,
                  onFavorite: () {},
                  onAdded: () => adds++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final sizes = find.byKey(const ValueKey('pos.size.L'));
      expect(sizes, findsNothing);
      await tester.tap(find.text('قميص قطني طويل الأكمام'));
      await tester.pumpAndSettle();
      expect(c.basket!.lines, isEmpty);
      final position = tester.getCenter(sizes);
      final colors = find.byType(AppColorSwatch);
      expect(colors, findsNWidgets(2));
      await tester.tap(colors.last);
      await tester.pumpAndSettle();
      expect(tester.getCenter(sizes), position);
      expect(tester.widget<AppButton>(sizes).onPressed, isNull);
      final price = tester.widget<AppBatchedMoneyText>(
        find.byType(AppBatchedMoneyText),
      );
      expect(price.money.amount, Decimal.parse('18.50'));
      await tester.tap(colors.first);
      await tester.pumpAndSettle();
      expect(optionLoads(c), 1);
      expect(tester.widget<AppButton>(sizes).onPressed, isNotNull);
      expect(c.basket!.lines, isEmpty);
      final add = find.text(PosKeys.addItem.ar);
      expect(tester.getCenter(add).dy, greaterThan(tester.getCenter(sizes).dy));
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(adds, 1);
      expect(c.basket!.lines.single.variant.id, 10);
      expect(find.byType(PosVariantPicker), findsNothing);
      expect(find.textContaining('في السلة'), findsOneWidget);
      await tester.ensureVisible(sizes);
      await tester.tap(sizes);
      await tester.pumpAndSettle();
      expect(adds, 2);
      expect(c.basket!.lines.last.variant.id, 12);
      expect(c.basket!.lines.last.quantity, Decimal.one);
      await tester.tap(find.text('قميص قطني طويل الأكمام'));
      await tester.pumpAndSettle();
      expect(sizes, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('remote stock is informational and never adds locally', (
    tester,
  ) async {
    final c = cashierController(lineCount: 0, otherBranches: true);
    addTearDown(c.close);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: PosCatalogProductTile(
            controller: c,
            view: PosCatalogView.compact,
            item: PosCatalogProduct({
              'product_id': 11,
              'variant_count': 1,
              'single_variant_id': 11,
              'name': 'Shirt',
              'price_min': '12.50',
              'available': '0',
            }),
            favorite: false,
            onFavorite: () {},
            onAdded: () => fail('Remote stock cannot be sold'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.elsewhere.en), findsOneWidget);
    expect(find.text(PosKeys.addItem.en), findsNothing);
    await tester.tap(find.text(PosKeys.otherBranches.en));
    await tester.pumpAndSettle();
    expect(find.textContaining('North'), findsOneWidget);
    expect(c.basket!.lines, isEmpty);
  });
}
