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
