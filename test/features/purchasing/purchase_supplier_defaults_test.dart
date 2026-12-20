import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart';

void main() {
  test('supplier defaults calculate due date from document calendar date', () {
    const defaults = PurchaseSupplierDefaults(
      supplierId: 2,
      currencyId: 3,
      paymentTermsDays: 30,
    );
    expect(defaults.currencyId, 3);
    expect(defaults.dueDateFor(DateTime(2026, 12, 19)), DateTime(2027, 1, 18));
  });

  test('missing supplier terms do not invent a due date', () {
    const defaults = PurchaseSupplierDefaults(
      supplierId: 1,
      currencyId: null,
      paymentTermsDays: null,
    );
    expect(defaults.dueDateFor(DateTime(2026, 12, 19)), isNull);
  });
}
