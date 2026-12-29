import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/features/sales/data/sales_json.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_return_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';

import 'sales_fixtures.dart';

void main() {
  test(
    'scans cap selected quantities and refund preview uses exact Money',
    () async {
      final cubit = SalesReturnCubit(TestSalesRepository(), returnFixture);
      addTearDown(cubit.close);
      cubit.scan('01234');
      expect(cubit.state.items[5]!.quantity, Decimal.one);
      cubit.scan('01234');
      cubit.scan('01234');
      expect(cubit.state.items[5]!.quantity, Decimal.fromInt(2));
      expect(cubit.estimate, dollars('24'));
    },
  );

  test(
    'network failure retains the exact UUID and immutable request on retry',
    () async {
      final repository = TestSalesRepository()..failFirst = true;
      final cubit = SalesReturnCubit(repository, returnFixture);
      addTearDown(cubit.close);
      cubit.scan('01234');
      cubit.details(cubit.state.items[5]!, reason: 'Fit');
      cubit.choose(RefundMethod.cash);

      await Future.wait([cubit.post(), cubit.post()]);
      expect(repository.submitted, hasLength(1));
      expect(cubit.state.retryRequired, isTrue);
      cubit.all();
      await cubit.post();
      expect(repository.submitted, hasLength(2));
      expect(repository.submitted.last, same(repository.submitted.first));
      expect(cubit.state.posted!.number, 'RET-18');

      final request = salesReturnPayload(repository.submitted.first);
      expect(
        request['request_id'],
        matches(RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$')),
      );
      expect(request['session_id'], 4);
      expect(request['items'], [
        {
          'sale_item_id': 5,
          'quantity': '1',
          'condition': 'SELLABLE',
          'reason': 'Fit',
          'restock': true,
        },
      ]);
    },
  );

  test(
    'anonymous credit preserves the selected customer across an uncertain retry',
    () async {
      final repository = TestSalesRepository()..failFirst = true;
      final cubit = SalesReturnCubit(
        repository,
        salesReturnFixture(
          returnFixture.lines,
          original: salesInvoiceFixture(customerId: null, customer: null),
          assignment: (allowed: true, canSearch: true, canQuickAdd: false),
        ),
      );
      addTearDown(cubit.close);
      expect(
        cubit.blocked(RefundMethod.credit),
        SalesKeys.chooseReturnCustomer,
      );
      const chosen = (id: 55, label: 'Customer option', phone: '0999000000');
      cubit.selectCustomer(chosen);
      cubit.scan('01234');
      cubit.details(cubit.state.items[5]!, reason: 'Fit');
      cubit.choose(RefundMethod.credit);
      await cubit.post();
      expect(cubit.state.customer, chosen);
      expect(cubit.state.retryRequired, isTrue);
      cubit.selectCustomer(null);
      await cubit.post();
      expect(repository.submitted, hasLength(2));
      expect(repository.submitted.last, same(repository.submitted.first));
      expect(salesReturnPayload(repository.submitted.last)['customer_id'], 55);
      expect(
        salesReturnPayload(repository.submitted.last),
        isNot(contains('session_id')),
      );
      expect(cubit.context.invoice.customerId, isNull);
    },
  );

  test('anonymous cash and named credit omit the optional customer', () async {
    for (final (named, method) in [
      (true, RefundMethod.credit),
      (false, RefundMethod.cash),
    ]) {
      final repository = TestSalesRepository();
      final cubit = SalesReturnCubit(
        repository,
        salesReturnFixture(
          returnFixture.lines,
          original: named
              ? invoice
              : salesInvoiceFixture(customerId: null, customer: null),
          assignment: (allowed: true, canSearch: true, canQuickAdd: true),
        ),
      );
      addTearDown(cubit.close);
      cubit.selectCustomer((id: 55, label: 'Test customer', phone: null));
      expect(cubit.state.customer?.id, named ? null : 55);
      cubit.scan('01234');
      cubit.details(cubit.state.items[5]!, reason: 'Fit');
      cubit.choose(method);
      await cubit.post();
      expect(
        salesReturnPayload(repository.submitted.single),
        isNot(contains('customer_id')),
      );
    }
  });

  test('missing and denied assignment capability block anonymous credit', () {
    for (final assignment in [
      null,
      (allowed: false, canSearch: true, canQuickAdd: true),
    ]) {
      final cubit = SalesReturnCubit(
        TestSalesRepository(),
        salesReturnFixture(
          returnFixture.lines,
          original: salesInvoiceFixture(customerId: null, customer: null),
          assignment: assignment,
        ),
      );
      addTearDown(cubit.close);
      expect(cubit.canAssignCustomer, isFalse);
      cubit.selectCustomer((id: 55, label: 'Test customer', phone: null));
      cubit.choose(RefundMethod.credit);
      expect(cubit.state.customer, isNull);
      expect(cubit.state.method, isNull);
    }
  });

  test('split returns catch up to the exact original invoice total', () {
    final source = returnFixture.lines.single;
    final original = returnFixture.invoice;
    final invoice = (
      id: original.id,
      saleId: original.saleId,
      number: original.number,
      date: original.date,
      branchId: original.branchId,
      customerId: original.customerId,
      customer: original.customer,
      cashier: original.cashier,
      branch: original.branch,
      sessionId: original.sessionId,
      invoiceNumber: original.invoiceNumber,
      currency: original.currency,
      total: dollars('10.01'),
      paymentStatus: original.paymentStatus,
      refundMethod: original.refundMethod,
      hasReturn: original.hasReturn,
    );
    final sold = Decimal.fromInt(3);
    var prior = dollars('0');
    for (final (index, expected) in ['3.34', '3.33', '3.34'].indexed) {
      final returned = Decimal.fromInt(index);
      final context = (
        invoice: invoice,
        warehouseId: returnFixture.warehouseId,
        sessionId: returnFixture.sessionId,
        paid: invoice.total,
        cashLimit: invoice.total - prior,
        previousRefund: prior,
        rounding: MoneyRounding(decimalPlaces: 2),
        hasDamagedWarehouse: true,
        blockedReasons: <String>{},
        customerAssignment: null,
        lines: [
          (
            id: source.id,
            product: source.product,
            sku: source.sku,
            color: source.color,
            size: source.size,
            productId: null,
            variantId: null,
            sold: sold,
            returned: returned,
            remaining: sold - returned,
            refundPrice: dollars('3.3367'),
            refundValue: invoice.total,
            barcodes: source.barcodes,
          ),
        ],
      );
      final next = returnEstimate(context, [
        (
          saleItemId: source.id,
          quantity: Decimal.one,
          condition: ReturnCondition.sellable,
          reason: 'Fit',
          restock: true,
        ),
      ]);
      expect(next, dollars(expected));
      prior += next;
    }
    expect(prior, invoice.total);
  });

  test('empty return does not request posting', () async {
    final repository = TestSalesRepository();
    final cubit = SalesReturnCubit(repository, returnFixture);
    addTearDown(cubit.close);
    cubit.choose(RefundMethod.credit);
    await cubit.post();
    expect(repository.submitted, isEmpty);
  });

  test('each paid sale amount remains in its source currency', () {
    final result = returnEstimate(returnFixture, [
      (
        saleItemId: 5,
        quantity: Decimal.parse('0.5'),
        condition: ReturnCondition.damaged,
        reason: 'Damaged',
        restock: true,
      ),
    ]);
    expect(result, dollars('6'));
  });
}
