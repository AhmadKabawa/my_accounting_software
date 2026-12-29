import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_entry_line.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_form.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/matrix/purchase_variant_matrix.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unpriced proposals require explicit cost in the shared matrix', () {
    final line = PurchaseFormLine(
      productId: 1,
      productName: 'Product',
      variantLabel: 'Blue',
      variantId: 2,
      warehouseId: 3,
      quantity: Decimal.fromInt(5),
      unitCost: Decimal.zero,
      needsCost: true,
    );
    final form = PurchaseInvoiceForm(
      branchId: 1,
      invoiceDate: DateTime(2026, 12, 26),
      supplierId: 9,
      currency: PurchaseCurrencyOption(
        id: 1,
        code: 'USD',
        name: 'Dollar',
        isBase: true,
        rounding: MoneyRounding(decimalPlaces: 2),
      ),
      exchangeRate: '1',
      warehouseId: 3,
      lines: [line],
    );
    expect(form.previewTotal, isNull);
    expect(form.toDraft(), isNull);
    expect(form.moveToWarehouse(4).lines.single.needsCost, isTrue);

    final matrix = PurchaseVariantMatrix(
      variants: const [PurchaseVariantOption(id: 2, productId: 1, sku: 'S')],
      warehouseId: 3,
      currencyId: 1,
      currencyDecimalPlaces: 2,
      noColorLabel: 'No color',
      noSizeLabel: 'No size',
      entryValues: {2: (quantity: line.quantity, cost: null)},
    );
    addTearDown(matrix.dispose);
    expect(matrix.uniformValue(PurchaseVariantMatrix.costLayer), isEmpty);
    expect(matrix.exportLines, throwsArgumentError);
    matrix.fillUnitCost(Decimal.zero);
    expect(matrix.exportLines, throwsArgumentError);

    matrix.fillUnitCost(Decimal.parse('2.50'));
    final exported = matrix.exportLines().single;
    final priced = form.applyProduct(
      productId: 1,
      productName: 'Product',
      variantLabels: {2: 'Blue'},
      entries: [
        PurchaseEntryLine(
          variantId: exported.variantId,
          warehouseId: exported.warehouseId,
          quantity: exported.quantity,
          unitCost: exported.unitCost.amount,
        ),
      ],
    );
    expect(priced.lines.single.needsCost, isFalse);
    expect(priced.lines.single.unitCost, Decimal.parse('2.50'));
    expect(priced.toDraft(), isNotNull);
  });
}
