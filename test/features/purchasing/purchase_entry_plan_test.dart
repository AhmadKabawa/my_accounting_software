import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_entry_plan.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_entry_value_section.dart';

import '../../helpers/localized_app.dart';

PurchaseVariantOption _variant(int id, int color, int size) =>
    PurchaseVariantOption(
      id: id,
      productId: 1,
      sku: 'S$id',
      colorId: color,
      sizeId: size,
    );

final _variants = [
  _variant(1, 1, 1),
  _variant(2, 1, 2),
  _variant(3, 2, 1),
  _variant(4, 2, 2),
];

PurchaseEntryPlan _plan() =>
    PurchaseEntryPlan(
        variants: _variants,
        costDecimals: 2,
        defaultWarehouseId: 7,
      )
      ..setValue(PurchaseEntryField.quantity, 'p', '3')
      ..setValue(PurchaseEntryField.cost, 'p', '10.50');

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('invoice cost entry sends exact decimals to the variant plan', (
    tester,
  ) async {
    final plan = _plan();
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: PurchaseEntryValueSection(
            plan: plan,
            field: PurchaseEntryField.cost,
            warehouses: const [],
            currencyCode: 'USD',
            onChanged: () {},
          ),
        ),
      ),
    );
    expect(find.byType(AppMoneyInput), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '15.25');
    expect(
      plan.build()!.map((line) => line.unitCost),
      everyElement(Decimal.parse('15.25')),
    );
  });

  test('product level applies one value to every variant', () {
    final lines = _plan().build()!;
    expect(lines.map((line) => line.variantId), [1, 2, 3, 4]);
    expect(lines.every((line) => line.warehouseId == 7), isTrue);
    expect(
      lines.every((line) => line.unitCost == Decimal.parse('10.5')),
      isTrue,
    );
  });

  test('excluded variants get no data', () {
    final plan = _plan()..excluded.addAll({2, 4});
    expect(plan.build()!.map((line) => line.variantId), [1, 3]);
  });

  test('changing level keeps typed values and overrides one group', () {
    final plan = _plan()
      ..setLevel(PurchaseEntryField.cost, PurchaseEntryLevel.color)
      ..setValue(PurchaseEntryField.cost, 'c2', '12');
    expect(plan.build()!.map((line) => line.unitCost.toString()), [
      '10.5',
      '10.5',
      '12',
      '12',
    ]);
  });

  test('missing cost blocks the whole entry and is counted', () {
    final plan = PurchaseEntryPlan(variants: _variants, costDecimals: 2)
      ..setValue(PurchaseEntryField.quantity, 'p', '1');
    expect(plan.build(), isNull);
    expect(plan.incompleteCount, 4);
  });

  test('zero quantity skips a group without requiring a cost', () {
    final plan =
        PurchaseEntryPlan(
            variants: _variants,
            costDecimals: 2,
            defaultWarehouseId: 7,
          )
          ..setLevel(PurchaseEntryField.quantity, PurchaseEntryLevel.size)
          ..setValue(PurchaseEntryField.quantity, 's1', '2')
          ..setValue(PurchaseEntryField.quantity, 's2', '0')
          ..setValue(PurchaseEntryField.cost, 'p', '5');
    expect(plan.build()!.map((line) => line.variantId), [1, 3]);
  });

  test('too many cost decimals are rejected', () {
    final plan = _plan()..setValue(PurchaseEntryField.cost, 'p', '1.234');
    expect(plan.build(), isNull);
  });

  test('prefill restores the coarsest exact levels and exclusions', () {
    final source = _plan()
      ..excluded.add(4)
      ..setLevel(PurchaseEntryField.cost, PurchaseEntryLevel.color)
      ..setValue(PurchaseEntryField.cost, 'c2', '12');
    final lines = source.build()!;
    final restored = PurchaseEntryPlan(variants: _variants, costDecimals: 2)
      ..prefill(lines);
    expect(restored.excluded, {4});
    expect(restored.levels[PurchaseEntryField.cost], PurchaseEntryLevel.color);
    expect(
      restored.levels[PurchaseEntryField.quantity],
      PurchaseEntryLevel.product,
    );
    expect(restored.build(), lines);
  });
}
