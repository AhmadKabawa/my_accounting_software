import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';

void main() {
  group('PaymentAllocationPlanner', () {
    test('allocates same-currency debt oldest-first and leaves advance', () {
      final plan = PaymentAllocationPlanner.allocateOldestFirst(
        payment: Money.parse('90', 1),
        documents: [
          OpenPaymentDocument(
            id: 3,
            documentDate: DateTime(2026, 3),
            currencyId: 1,
            remaining: Money.parse('60', 1),
          ),
          OpenPaymentDocument(
            id: 2,
            documentDate: DateTime(2026, 1),
            currencyId: 1,
            remaining: Money.parse('40', 1),
          ),
          OpenPaymentDocument(
            id: 1,
            documentDate: DateTime(2026, 1),
            currencyId: 1,
            remaining: Money.parse('20', 1),
          ),
          OpenPaymentDocument(
            id: 4,
            documentDate: DateTime(2026, 2),
            currencyId: 2,
            remaining: Money.parse('100', 2),
          ),
        ],
      );
      expect(plan.allocations.map((item) => item.documentId), [1, 2, 3]);
      expect(
        plan.allocations.map((item) => item.settledAmount.toPlainString()),
        ['20', '40', '30'],
      );
      expect(plan.unallocated, Money.zero(1));
    });

    test('requires explicit positive FX for cross-currency debt', () {
      final allocation = PaymentAllocationPlanner.explicitFxDebt(
        documentId: 12,
        settledAmount: Money.parse('100', 2),
        sourceAmount: Money.parse('10', 1),
        exchangeRate: Decimal.parse('10'),
      );
      expect(allocation.documentId, 12);
      expect(allocation.exchangeRate, Decimal.parse('10'));
      expect(
        () => PaymentAllocationPlanner.explicitFxDebt(
          documentId: 12,
          settledAmount: Money.parse('100', 2),
          sourceAmount: Money.parse('10', 1),
          exchangeRate: Decimal.zero,
        ),
        throwsArgumentError,
      );
    });

    test('rejects non-positive payment and advance', () {
      expect(
        () => PaymentAllocationPlanner.allocateOldestFirst(
          payment: Money.zero(1),
          documents: const [],
        ),
        throwsArgumentError,
      );
      expect(
        () => PaymentAllocationPlanner.advance(amount: Money.zero(1)),
        throwsArgumentError,
      );
    });
  });
}
