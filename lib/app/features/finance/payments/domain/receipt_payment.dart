import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

/// Retains the saved id after a failed post. A reference also permits recovery
/// when the server accepted the insert but its response did not arrive.
class ReceiptPayment {
  ReceiptPayment(this.repository, this.draft);
  final PaymentVouchersRepository repository;
  final PaymentVoucherDraft draft;
  int? _id;
  bool _busy = false;
  Future<void> call() async {
    if (_busy) return;
    _busy = true;
    try {
      final reference = draft.referenceNumber!;
      if (_id == null) {
        final page = (await repository.getVouchers(
          PaymentVoucherListQuery(
            search: reference,
            partyId: draft.partyId,
            branchId: draft.branchId,
            type: PaymentVoucherTypeFilter.supplierPayment,
          ),
        )).fold((f) => throw f, (v) => v);
        _id = page.items
            .where(
              (v) =>
                  v.referenceNumber == reference &&
                  v.context == PaymentVoucherContext.onPurchaseReceipt,
            )
            .firstOrNull
            ?.id;
      }
      if (_id == null) {
        _id = (await repository.createDraft(
          draft,
        )).fold((f) => throw f, (v) => v.id);
      } else {
        final old = (await repository.getVoucher(
          _id!,
        )).fold((f) => throw f, (v) => v);
        if (old.status == PaymentVoucherStatus.posted) return;
        if (old.status != PaymentVoucherStatus.draft)
          throw const ValidationFailure();
        if (old.allocations.isEmpty || old.lines.isEmpty) {
          (await repository.updateDraft(
            _id!,
            draft,
          )).fold((f) => throw f, (_) {});
        }
      }
      (await repository.postPayment(_id!)).fold((f) => throw f, (_) {});
    } finally {
      _busy = false;
    }
  }
}

/// Calculates only the amount that can be allocated to this purchase invoice.
class ReceiptPaymentPlan {
  const ReceiptPaymentPlan(this.distribution, this.document);
  final PaymentDistribution distribution;
  final OpenPaymentDocument document;

  List<PaymentVoucherAllocationDraft> _allocate(List<PaymentEntry> lines) =>
      distribution.distribute(
        [
          for (final line in lines)
            PaymentEntry(
              account: line.account,
              text: line.text,
              method: line.method,
            )..sources[document.id] = line.text,
        ],
        [document],
      );

  Money remaining(List<PaymentEntry> lines) => _allocate(lines).fold(
    document.remaining,
    (rest, allocation) => rest - allocation.settledAmount,
  );

  String suggest(List<PaymentEntry> otherLines, int currencyId) {
    final remainder = remaining(otherLines);
    if (!remainder.isPositive) return '';
    final rate = distribution.rate(currencyId, remainder.currencyId);
    return Money(
      (remainder.amount / rate).toDecimal(scaleOnInfinitePrecision: 24),
      currencyId,
    ).rounded(distribution.rounding[currencyId]!).toPlainString();
  }

  PaymentVoucherDraft? prepare(
    List<PaymentEntry> lines, {
    required int? party,
    required int branch,
    required String reference,
  }) {
    if (party == null ||
        lines.isEmpty ||
        lines.any((line) => line.account == null || !line.amount.isPositive)) {
      return null;
    }
    for (final line in lines) {
      final currencyId = line.account!.currencyId;
      if (currencyId != distribution.base &&
          !distribution.quotes.containsKey((
            currencyId,
            distribution.lineSide,
          ))) {
        throw StateError('Missing approved payment quote');
      }
    }
    return PaymentVoucherDraft(
      type: PaymentVoucherType.supplierPayment,
      context: PaymentVoucherContext.onPurchaseReceipt,
      branchId: branch,
      paymentDate: document.documentDate,
      partyId: party,
      referenceNumber: reference,
      allocations: _allocate(lines),
      lines: [
        for (final line in lines)
          PaymentVoucherLineDraft(
            financialAccountId: line.account!.id,
            currencyId: line.account!.currencyId,
            amount: line.amount,
            direction: PaymentLineDirection.outgoing,
            lineType: PaymentLineType.payment,
            method: line.method,
          ),
      ],
    )..validate();
  }
}
