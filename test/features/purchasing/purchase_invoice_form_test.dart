import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_entry_plan.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_form.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';

PurchaseEntryLine _entry(
  int variant, {
  int warehouse = 2,
  String cost = '10',
}) => PurchaseEntryLine(
  variantId: variant,
  warehouseId: warehouse,
  quantity: Decimal.one,
  unitCost: Decimal.parse(cost),
);

PurchaseInvoiceForm _apply(
  PurchaseInvoiceForm form,
  List<PurchaseEntryLine> entries,
) => form.applyProduct(
  productId: 5,
  productName: 'Shirt',
  variantLabels: const {},
  entries: entries,
);

void main() {
  final empty = PurchaseInvoiceForm(
    branchId: 1,
    supplierId: 1,
    invoiceDate: DateTime(2026, 12, 24),
    exchangeRate: '1',
    currency: PurchaseCurrencyOption(
      id: 1,
      code: 'USD',
      name: 'Dollar',
      isBase: true,
      rounding: MoneyRounding(decimalPlaces: 2),
    ),
  );

  test('a form without lines cannot be saved', () {
    expect(empty.toDraft(), isNull);
  });

  test('re-entering a product replaces its lines and keeps identity', () {
    final saved = empty.copyWith(
      lines: [
        PurchaseFormLine(
          id: 40,
          productId: 5,
          productName: 'Shirt',
          variantLabel: 'S',
          variantId: 1,
          warehouseId: 2,
          quantity: Decimal.one,
          unitCost: Decimal.one,
          tax: Decimal.parse('0.5'),
        ),
      ],
    );
    final form = _apply(saved, [_entry(1), _entry(2)]);
    expect(form.lines.map((line) => line.id), [40, null]);
    expect(form.lines.first.tax, Decimal.parse('0.5'));
    expect(form.toDraft()!.lines, hasLength(2));
  });

  test('a variant split over warehouses cannot be re-entered', () {
    final form = _apply(empty, [_entry(1), _entry(1, warehouse: 3)]);
    expect(form.canReenter(5), isFalse);
  });

  test('a discount above the lines is rejected', () {
    final form = _apply(empty, [_entry(1)]).copyWith(discount: '11');
    expect(form.toDraft(), isNull);
  });

  test('the base estimate converts the total with the invoice rate', () {
    final form = _apply(empty, [_entry(1)]).copyWith(exchangeRate: '1.5');
    final base = PurchaseCurrencyOption(
      id: 2,
      code: 'EUR',
      name: 'Euro',
      isBase: true,
      rounding: MoneyRounding(decimalPlaces: 2),
    );
    expect(form.previewBaseTotal(base)!.amount, Decimal.parse('15'));
    expect(form.copyWith(exchangeRate: '').previewBaseTotal(base), isNull);
  });

  test('moving the warehouse keeps every other line value', () {
    final form = _apply(empty, [_entry(1), _entry(2)]).moveToWarehouse(9);
    expect(form.lines.map((line) => line.warehouseId), [9, 9]);
    expect(form.lines.map((line) => line.variantId), [1, 2]);
  });

  test('new foreign-currency invoices require a server-approved quote', () {
    final foreign = PurchaseCurrencyOption(
      id: 2,
      code: 'SYP',
      name: 'Syrian pound',
      isBase: false,
      rounding: MoneyRounding(decimalPlaces: 0),
    );
    final form = _apply(
      empty.copyWith(currency: foreign, exchangeRate: '0.00645'),
      [_entry(1)],
    );
    expect(form.toDraft(baseCurrencyId: 1), isNull);

    final quote = ApprovedExchangeRate(
      fromCurrencyId: 2,
      toCurrencyId: 1,
      rate: Decimal.parse('0.00645'),
      source: 'manual',
      rateId: 12,
      rateDate: DateTime(2026, 12, 24),
    );
    expect(form.toDraft(baseCurrencyId: 1, approvedRate: quote), isNotNull);
  });

  test('a legacy FX response still requires a non-empty audit reason', () {
    final foreign = PurchaseCurrencyOption(
      id: 2,
      code: 'SYP',
      name: 'Syrian pound',
      isBase: false,
      rounding: MoneyRounding(decimalPlaces: 0),
    );
    final quote = ApprovedExchangeRate(
      fromCurrencyId: 2,
      toCurrencyId: 1,
      rate: Decimal.parse('0.00645'),
      source: 'manual',
      rateId: 12,
      rateDate: DateTime(2026, 12, 24),
    );
    final changed = _apply(
      empty.copyWith(currency: foreign, exchangeRate: '0.0065'),
      [_entry(1)],
    );
    expect(changed.toDraft(baseCurrencyId: 1, approvedRate: quote), isNull);
    expect(
      changed
          .copyWith(exchangeRateReason: 'Supplier invoice quote')
          .toDraft(baseCurrencyId: 1, approvedRate: quote),
      isNotNull,
    );
  });

  test(
    'unchanged saved FX remains editable when the current quote changes',
    () {
      final foreign = PurchaseCurrencyOption(
        id: 2,
        code: 'SYP',
        name: 'Syrian pound',
        isBase: false,
        rounding: MoneyRounding(decimalPlaces: 0),
      );
      final quote = ApprovedExchangeRate(
        fromCurrencyId: 2,
        toCurrencyId: 1,
        rate: Decimal.parse('0.0065'),
        source: 'manual',
        rateId: 13,
        rateDate: DateTime(2026, 12, 24),
      );
      final existing = _apply(
        empty.copyWith(
          invoiceId: 28,
          currency: foreign,
          exchangeRate: '0.00645',
          initialExchangeRate: '0.00645',
          initialExchangeRateReason: '',
        ),
        [_entry(1)],
      );
      expect(
        existing.toDraft(baseCurrencyId: 1, approvedRate: quote),
        isNotNull,
      );
    },
  );
}
