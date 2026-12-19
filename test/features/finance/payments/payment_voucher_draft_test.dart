import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';

void main() {
  PaymentVoucherDraft validDraft() => PaymentVoucherDraft(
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
        method: PaymentMethod.cash,
      ),
    ],
    allocations: [
      PaymentVoucherAllocationDraft(
        kind: PaymentAllocationKind.debt,
        documentId: 11,
        debtCurrencyId: 1,
        sourceCurrencyId: 1,
        settledAmount: Money.parse('25', 1),
        sourceAmount: Money.parse('25', 1),
      ),
    ],
  );

  test('accepts valid same-currency supplier payment', () {
    expect(validDraft().validate, returnsNormally);
  });

  test('requires an explicit positive FX rate for cross-currency allocation', () {
    final draft = validDraft();
    expect(
      () => PaymentVoucherDraft(
        type: draft.type,
        context: draft.context,
        branchId: draft.branchId,
        partyId: draft.partyId,
        paymentDate: draft.paymentDate,
        lines: draft.lines,
        allocations: [
          PaymentVoucherAllocationDraft(
            kind: PaymentAllocationKind.debt,
            documentId: 11,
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

  test('requires a party and at least one payment line', () {
    final draft = validDraft();
    expect(
      () => PaymentVoucherDraft(
        type: draft.type,
        context: draft.context,
        branchId: draft.branchId,
        paymentDate: draft.paymentDate,
        lines: draft.lines,
        allocations: draft.allocations,
      ).validate(),
      throwsArgumentError,
    );
  });
}
