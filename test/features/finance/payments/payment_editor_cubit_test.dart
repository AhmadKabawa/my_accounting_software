import 'package:flutter_test/flutter_test.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'payment_fixture.dart';

void main() {
  test(
    'validation points to the exact source line and open document',
    () async {
      final c = PaymentEditorCubit(VoucherRepo(), VoucherRefs(), 1, id: 5);
      addTearDown(c.close);
      await c.load();
      final line = c.lines.single;
      line.sources[8] = '-1';
      expect(c.invalidAllocation?.line, same(line));
      expect(c.invalidAllocation?.documentId, 8);
      expect(c.invalidAllocation?.invalidInput, isTrue);
      line.sources[8] = '999999999999';
      expect(c.invalidAllocation?.invalidInput, isFalse);
      line.sources[8] = '1';
      expect(c.invalidAllocation, isNull);
      line.account = null;
      await c.save(false);
      expect(c.validateLines, isTrue);
      expect(c.error, KeyText.required);
    },
  );

  test(
    'failed update rereads persisted voucher and keeps local edits',
    () async {
      final repo = VoucherRepo(),
          c = PaymentEditorCubit(repo, VoucherRefs(), 1, id: 5);
      addTearDown(c.close);
      await c.load();
      c.reference = 'edited';
      c.change();
      c.auto();
      await Future.wait([c.save(false), c.save(false)]);
      expect(repo.reads, 2);
      expect(c.partial, isTrue);
      expect(c.reference, 'edited');
      expect(c.dirty, isTrue);
    },
  );
  test(
    'oldest due first, cross currency settlement, advance in source currency',
    () {
      final refs = VoucherRefs()..base = 1;
      refs.rounding[2] = MoneyRounding(decimalPlaces: 2);
      refs.rounding[1] = MoneyRounding(decimalPlaces: 2);
      final c = PaymentEditorCubit(VoucherRepo(), refs, 1)..party = 1;
      addTearDown(c.close);
      c.lines.single
        ..account = account
        ..text = '20';
      c.quotes[(2, 'SELL')] = PaymentExchangeRate(
        fromCurrencyId: 2,
        toCurrencyId: 1,
        rate: Decimal.fromInt(10),
        source: 'approved',
        rateDate: DateTime(2026),
      );
      c.docs = [
        for (final i in [1, 2])
          OpenPaymentDocument(
            id: i,
            documentDate: DateTime(2026, 1, i),
            dueDate: DateTime(2026, 2, 4 - i),
            currencyId: 2,
            remaining: Money.parse('55', 2),
            documentKind: PaymentAllocationDocumentKind.purchaseInvoice,
          ),
      ];
      c.auto();
      final a = c.draft().allocations;
      expect(a.first.documentId, 2);
      expect(a.first.sourceAmount, Money.parse('5.5', 1));
      expect(a.first.settledAmount, Money.parse('55', 2));
      expect(a.last.sourceAmount, Money.parse('9', 1));
      expect(a.last.kind, PaymentAllocationKind.advance);
      c.type = PaymentVoucherType.customerReceipt;
      expect(() => c.plan.rate(1, 2), throwsA(anything));
    },
  );
}
