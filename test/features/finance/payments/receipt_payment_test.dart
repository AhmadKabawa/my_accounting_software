import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/receipt_payment.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:decimal/decimal.dart';
import 'payment_fixture.dart';

class _PaymentRepo extends VoucherRepo {
  int creates = 0, posts = 0;
  late PaymentVoucher record;
  @override
  Future<Either<Failure, PaymentVoucher>> createDraft(
    PaymentVoucherDraft d,
  ) async {
    creates++;
    record = PaymentVoucher(
      id: 5,
      type: d.type,
      context: d.context,
      status: PaymentVoucherStatus.draft,
      branchId: 1,
      partyId: 1,
      paymentDate: d.paymentDate,
      lines: voucher.lines,
      allocations: [
        PaymentVoucherAllocation(
          id: 7,
          kind: d.allocations.single.kind,
          sourceCurrencyId: 1,
          debtCurrencyId: 1,
          settledAmount: amount,
          sourceAmount: amount,
        ),
      ],
    );
    return Right(record);
  }

  @override
  Future<Either<Failure, PaymentVoucher>> getVoucher(int id) async =>
      Right(creates == 0 ? voucher : record);
  @override
  Future<Either<Failure, Map<String, dynamic>>> postPayment(int id) async {
    expect(id, 5);
    posts++;
    return posts == 1 ? const Left(NetworkFailure()) : const Right({});
  }
}

void main() {
  test('retry posts the same ON_PURCHASE_RECEIPT draft', () async {
    final repo = _PaymentRepo();
    final c = PaymentEditorCubit(repo, VoucherRefs(), 1, id: 5);
    addTearDown(c.close);
    await c.load();
    c.auto();
    final input = c.draft();
    final payment = ReceiptPayment(
      repo,
      PaymentVoucherDraft(
        type: input.type,
        context: PaymentVoucherContext.onPurchaseReceipt,
        branchId: 1,
        partyId: 1,
        paymentDate: input.paymentDate,
        referenceNumber: 'PI-test',
        lines: input.lines,
        allocations: input.allocations,
      ),
    );
    await expectLater(payment(), throwsA(isA<NetworkFailure>()));
    await payment();
    expect(repo.creates, 1);
    expect(repo.posts, 2);
  });
  test(
    'local payments invert configured source side, receipts use their own policy',
    () {
      final refs = VoucherRefs()..base = 1;
      final c = PaymentEditorCubit(VoucherRepo(), refs, 1);
      addTearDown(c.close);
      void quote(int id, String side, int price) {
        c.quotes[(id, side)] = PaymentExchangeRate(
          fromCurrencyId: id,
          toCurrencyId: 1,
          rate: Decimal.fromInt(price),
          source: 'approved',
          rateDate: DateTime(2026),
        );
      }

      quote(2, 'BUY', 4);
      quote(2, 'SELL', 5);
      quote(3, 'SELL', 20);
      quote(3, 'BUY', 15);
      quote(3, 'BOOK', 18);
      expect(c.plan.rate(2, 3), Decimal.fromInt(5));
      c.type = PaymentVoucherType.customerReceipt;
      expect(c.plan.rate(2, 3), Decimal.fromInt(3));
      refs.policy['RECEIPT_USD'] = 'BOOK';
      expect(c.plan.rate(1, 3), Decimal.fromInt(18));
    },
  );
}
