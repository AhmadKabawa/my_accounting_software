part of 'purchase_invoice_editor_cubit.dart';

extension PurchaseInvoicePayment on PurchaseInvoiceEditorCubit {
  bool canPay(int branch) => PurchaseInvoiceAccess.canOperate(
    _readAccess(),
    branch,
    PurchaseInvoiceAccess.paymentsPermission,
  );
  bool pendingPayment(int id) => _payment != null && _paymentInvoice == id;

  Future<void> postWithPayment(Future<void> Function() pay) async {
    final current = state;
    if (current is! PurchaseInvoiceEditorReady ||
        current.isBusy ||
        current.invoice?.isDraft != true ||
        !canPay(current.branchId))
      return;
    final id = current.invoice!.id;
    await postOnCredit();
    if (isClosed) return;
    final latest = state;
    if (latest is! PurchaseInvoiceEditorReady ||
        latest.invoice?.id != id ||
        latest.invoice?.isPosted != true ||
        latest.requiresReview)
      return;
    _payment = pay;
    _paymentInvoice = id;
    await retryPayment();
  }

  Future<void> retryPayment() async {
    final current = state;
    if (current is! PurchaseInvoiceEditorReady ||
        current.isBusy ||
        current.invoice?.isPosted != true ||
        !pendingPayment(current.invoice!.id) ||
        !canPay(current.branchId))
      return;
    final invoice = current.invoice!;
    _startPayment(current);
    try {
      await _payment!();
      _payment = null;
      if (!isClosed) {
        _showInvoice(invoice);
        await load(invoice.id);
      }
    } catch (e) {
      if (!isClosed)
        _showFailure(current, e is Failure ? e : const ServerFailure());
    }
  }
}
