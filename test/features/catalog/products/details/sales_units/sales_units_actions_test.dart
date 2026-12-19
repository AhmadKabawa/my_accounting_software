import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const red = SalesUnitsSelectionRow(
    key: SavedSalesUnitsRowKey(1),
    colorKey: 'red',
  );
  const blue = SalesUnitsSelectionRow(
    key: DraftSalesUnitsRowKey('a'),
    colorKey: 'blue',
  );

  test('drafts are excluded from actions that need a saved row', () {
    final plan = SalesUnitsAction.price.plan([red, blue]);
    expect(plan.targets, [red]);
    expect(plan.excludedCount, 1);
    expect(plan.canRun, isTrue);
  });

  test('every pricing mutation excludes unsaved draft rows', () {
    for (final action in [
      SalesUnitsAction.price,
      SalesUnitsAction.completeMissing,
      SalesUnitsAction.percentage,
      SalesUnitsAction.copyFromList,
      SalesUnitsAction.clearAutomatic,
      SalesUnitsAction.priceCards,
      SalesUnitsAction.copyModelPrice,
      SalesUnitsAction.accountingCost,
      SalesUnitsAction.marketCost,
      SalesUnitsAction.marketCostHistory,
      SalesUnitsAction.status,
      SalesUnitsAction.generateBarcode,
      SalesUnitsAction.factoryBarcode,
      SalesUnitsAction.labels,
    ]) {
      final plan = action.plan([red, blue]);
      expect(plan.targets, [red], reason: action.name);
      expect(plan.excludedCount, 1, reason: action.name);
      expect(plan.canRun, isTrue, reason: action.name);
    }
  });

  test('history action requires one selected variant', () {
    const secondSaved = SalesUnitsSelectionRow(
      key: SavedSalesUnitsRowKey(2),
      colorKey: 'red',
    );
    final plan = SalesUnitsAction.marketCostHistory.plan([red, secondSaved]);
    expect(plan.block, SalesUnitsActionBlock.multipleTargets);
    expect(plan.canRun, isFalse);
  });

  test(
    'selection-free actions block empty selection and factory barcode is sequential',
    () {
      expect(
        SalesUnitsAction.price.plan(const []).block,
        SalesUnitsActionBlock.noTargets,
      );
      expect(
        SalesUnitsAction.factoryBarcode.mode,
        SalesUnitsActionMode.sequential,
      );
    },
  );

  test('draft-editable actions can include draft rows', () {
    for (final action in [
      SalesUnitsAction.unit,
      SalesUnitsAction.size,
      SalesUnitsAction.color,
    ]) {
      final plan = action.plan([red, blue]);
      expect(plan.targets, [red, blue], reason: action.name);
      expect(plan.canRun, isTrue, reason: action.name);
    }
  });

  test('editing a variant unit requires a selection', () {
    final plan = SalesUnitsAction.unit.plan(const []);
    expect(plan.targets, isEmpty);
    expect(plan.block, SalesUnitsActionBlock.noTargets);
    expect(plan.canRun, isFalse);
  });

  test('bulk color assignment accepts mixed source colors', () {
    const blueSaved = SalesUnitsSelectionRow(
      key: SavedSalesUnitsRowKey(2),
      colorKey: 'blue',
    );
    final plan = SalesUnitsAction.color.plan([red, blueSaved]);
    expect(plan.canRun, isTrue);
  });

  test(
    'unsaved panel close asks for confirmation before keeping the draft',
    () {
      expect(
        salesUnitsPanelCloseIntent(
          hasUnsavedChanges: true,
          confirmationVisible: false,
        ),
        SalesUnitsPanelCloseIntent.confirm,
      );
      expect(
        salesUnitsPanelCloseIntent(
          hasUnsavedChanges: false,
          confirmationVisible: false,
        ),
        SalesUnitsPanelCloseIntent.close,
      );
      expect(
        salesUnitsPanelCloseIntent(
          hasUnsavedChanges: true,
          confirmationVisible: true,
        ),
        SalesUnitsPanelCloseIntent.cancelConfirmation,
      );
    },
  );

  test('a group shortcut adds then removes its rows', () {
    bool isRed(SalesUnitsSelectionRow row) => row.colorKey == 'red';
    final added = toggleSalesUnitsGroup({'draft:a'}, [red, blue], isRed);
    expect(added, {'draft:a', 'id:1'});
    expect(toggleSalesUnitsGroup(added, [red, blue], isRed), {'draft:a'});
  });

  test('sequential target skips handled rows', () {
    expect(nextSalesUnitsTarget([red, blue], {red.key}), blue);
    expect(nextSalesUnitsTarget([red], {red.key}), isNull);
  });
}
