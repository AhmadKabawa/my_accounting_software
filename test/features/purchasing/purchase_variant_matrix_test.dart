import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/matrix/purchase_variant_matrix.dart';

const _variants = [
  PurchaseVariantOption(
    id: 1,
    productId: 4,
    sku: 'A',
    colorId: 10,
    colorName: 'Blue',
    sizeId: 20,
    sizeName: 'S',
  ),
  PurchaseVariantOption(
    id: 2,
    productId: 4,
    sku: 'B',
    colorId: 30,
    colorName: 'Red',
    sizeId: 40,
    sizeName: 'M',
  ),
];

void main() {
  late PurchaseVariantMatrix matrix;

  setUp(() {
    matrix = PurchaseVariantMatrix(
      variants: _variants,
      warehouseId: 9,
      currencyId: 2,
      currencyDecimalPlaces: 2,
      noColorLabel: 'No color',
      noSizeLabel: 'No size',
    );
  });

  tearDown(() => matrix.dispose());

  test('missing combinations are disabled and cannot be exported', () {
    final absent = const MatrixCellKey('10', '40');
    expect(matrix.controller.stateOf(absent), MatrixCellState.disabled);
    expect(
      matrix.controller.setCell(
        PurchaseVariantMatrix.quantityLayer,
        absent,
        '3',
      ),
      isFalse,
    );
    expect(matrix.exportLines(), isEmpty);
  });

  test('scanner increments only an existing variant and keeps typed cost', () {
    expect(matrix.incrementScannedVariant(1), isTrue);
    expect(matrix.incrementScannedVariant(1), isTrue);
    expect(matrix.incrementScannedVariant(999), isFalse);
    matrix.controller.setCell(
      PurchaseVariantMatrix.costLayer,
      const MatrixCellKey('10', '20'),
      '12.50',
    );
    final row = matrix.exportLines().single;
    expect(row.variantId, 1);
    expect(row.warehouseId, 9);
    expect(row.quantity, Decimal.parse('2'));
    expect(row.unitCost.toPlainString(), '12.5');
    expect(row.unitCost.currencyId, 2);
  });

  test('uniform cost and color quantities keep per-variant export', () {
    expect(matrix.fillUnitCost(Decimal.parse('12.50')).changed, 2);
    expect(matrix.fillQuantity(Decimal.parse('3'), colorId: 10).changed, 1);
    expect(matrix.fillQuantity(Decimal.parse('4'), colorId: 30).changed, 1);
    expect(matrix.fillQuantity(Decimal.one, colorId: 999).changed, 0);
    final lines = matrix.exportLines();
    expect(lines.map((line) => line.quantity.toString()), ['3', '4']);
    expect(lines.map((line) => line.unitCost.toPlainString()), [
      '12.5',
      '12.5',
    ]);
    expect(
      matrix.fillUnitCost(Decimal.zero).status,
      MatrixApplyStatus.invalidInput,
    );
    matrix.fillQuantity(Decimal.zero, colorId: 10);
    expect(matrix.exportLines().single.variantId, 2);
  });

  test('size, color and selected SKUs use one scope for both layers', () {
    final grid = PurchaseVariantMatrix(
      variants: const [
        ..._variants,
        PurchaseVariantOption(
          id: 3, productId: 4, sku: 'C',
          colorId: 10, colorName: 'Blue', sizeId: 40, sizeName: 'M',
        ),
      ],
      warehouseId: 9,
      currencyId: 2,
      currencyDecimalPlaces: 2,
      noColorLabel: '-',
      noSizeLabel: '-',
    );
    addTearDown(grid.dispose);
    const qty = PurchaseVariantMatrix.quantityLayer;
    const cost = PurchaseVariantMatrix.costLayer;
    const medium = MatrixScope.column('40');
    const blue = MatrixScope.row('10');
    const selected = MatrixScope.selection();
    expect(grid.fill(qty, Decimal.one, selected).changed, 0);
    expect(grid.fill(qty, Decimal.one, medium).changed, 2);
    expect(grid.fill(cost, Decimal.parse('9.25'), medium).changed, 2);
    expect(grid.exportLines().map((line) => line.variantId), [2, 3]);
    grid.fill(cost, Decimal.parse('7'), blue);
    grid.fill(qty, Decimal.parse('5'), blue);
    expect(grid.receivedCount, 3);
    grid.controller.selectionMode = true;
    grid.controller.toggleSelected(const MatrixCellKey('30', '20'));
    expect(grid.controller.selection, isEmpty);
    grid.controller.toggleSelected(const MatrixCellKey('10', '20'));
    grid.controller.toggleSelected(const MatrixCellKey('30', '40'));
    expect(grid.fill(qty, Decimal.parse('8'), selected).changed, 2);
    expect(grid.fill(cost, Decimal.parse('1.999'), selected).status,
        MatrixApplyStatus.invalidInput);
    expect(grid.exportLines().map((l) => l.quantity.toString()), ['8', '8', '5']);
    expect(grid.exportLines().map((l) => l.unitCost.toPlainString()),
        ['7', '9.25', '7']);
    grid.controller.undo();
    expect(grid.exportLines().map((l) => l.quantity.toString()), ['5', '1', '5']);
  });

  test('nonzero quantity requires positive cost before export', () {
    matrix.incrementScannedVariant(1);
    expect(matrix.exportLines, throwsArgumentError);
  });

  test('editing existing quantities preserves line accounting metadata', () {
    final existing = PurchaseInvoiceLineDraft(
      id: 21,
      variantId: 1,
      warehouseId: 9,
      quantity: Decimal.one,
      unitCost: Money.parse('12.50', 2),
      discount: Money.parse('1.50', 2),
      tax: Money.parse('2.25', 2),
      taxRateId: 3,
      notes: 'Supplier note',
    );
    final editing = PurchaseVariantMatrix(
      variants: _variants,
      warehouseId: 9,
      currencyId: 2,
      currencyDecimalPlaces: 2,
      noColorLabel: 'No color',
      noSizeLabel: 'No size',
      existingLines: [existing],
    );
    addTearDown(editing.dispose);
    editing.fillQuantity(Decimal.parse('3'), colorId: 10);

    final line = editing.exportLines().single;
    expect(line.quantity, Decimal.parse('3'));
    expect(line.id, existing.id);
    expect(line.discount, existing.discount);
    expect(line.tax, existing.tax);
    expect(line.taxRateId, existing.taxRateId);
    expect(line.notes, existing.notes);
  });
}
