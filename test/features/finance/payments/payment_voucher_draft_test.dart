import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';

void main() {
  PaymentVoucherDraft valid({int reason = 4}) => PaymentVoucherDraft(
    reasonId: reason,
    type: PaymentVoucherType.supplierPayment,
    context: PaymentVoucherContext.regularPayment,
    branchId: 1,
    partyId: 7,
    paymentDate: DateTime(2026, 12, 19),
    lines: [
      PaymentVoucherLineDraft(
        financialAccountId: 3,
        currencyId: 1,
        amount: Money.parse('25', 1),
        direction: PaymentLineDirection.outgoing,
        lineType: PaymentLineType.payment,
        method: PaymentMethod.cash,
      ),
    ],
    allocations: [
      PaymentVoucherAllocationDraft(
        kind: PaymentAllocationKind.debt,
        documentId: 11,
        documentKind: PaymentAllocationDocumentKind.purchaseInvoice,
        debtCurrencyId: 1,
        sourceCurrencyId: 1,
        settledAmount: Money.parse('25', 1),
        sourceAmount: Money.parse('25', 1),
      ),
    ],
  );
  test('reason must be positive', () {
    expect(valid().reasonId, 4);
    expect(valid(reason: 0).validate, throwsArgumentError);
  });
  test(
    'accepts valid supplier payment',
    () => expect(valid().validate, returnsNormally),
  );
  test('requires positive FX rate for cross currency allocation', () {
    final d = valid();
    expect(
      () => PaymentVoucherDraft(
        type: d.type,
        context: d.context,
        branchId: d.branchId,
        partyId: d.partyId,
        paymentDate: d.paymentDate,
        lines: d.lines,
        allocations: [
          PaymentVoucherAllocationDraft(
            kind: PaymentAllocationKind.debt,
            documentId: 11,
            documentKind: PaymentAllocationDocumentKind.purchaseInvoice,
            debtCurrencyId: 2,
            sourceCurrencyId: 1,
            settledAmount: Money.parse('100', 2),
            sourceAmount: Money.parse('10', 1),
            exchangeRate: Decimal.zero,
          ),
        ],
      ).validate(),
      throwsArgumentError,
    );
  });
  test('requires party and full allocation', () {
    final d = valid();
    expect(
      () => PaymentVoucherDraft(
        type: d.type,
        context: d.context,
        branchId: d.branchId,
        paymentDate: d.paymentDate,
        lines: d.lines,
        allocations: d.allocations,
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => PaymentVoucherDraft(
        type: d.type,
        context: d.context,
        branchId: d.branchId,
        partyId: d.partyId,
        paymentDate: d.paymentDate,
        lines: d.lines,
        allocations: const [],
      ).validate(),
      throwsArgumentError,
    );
  });
  test('refund direction must match line type', () {
    expect(
      () => PaymentVoucherDraft(
        type: PaymentVoucherType.refund,
        context: PaymentVoucherContext.regularPayment,
        branchId: 1,
        partyId: 7,
        paymentDate: DateTime(2026, 12, 19),
        lines: [
          PaymentVoucherLineDraft(
            financialAccountId: 3,
            currencyId: 1,
            amount: Money.parse('10', 1),
            direction: PaymentLineDirection.outgoing,
            lineType: PaymentLineType.payment,
            method: PaymentMethod.cash,
          ),
        ],
        allocations: const [],
      ).validate(),
      throwsArgumentError,
    );
  });
}
