import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:decimal/decimal.dart';

import 'purchase_return.dart';
import 'return_access.dart';
import 'return_draft.dart';
import 'return_query.dart';

class ReturnSaveUnavailable implements Exception {
  const ReturnSaveUnavailable();
}

class ReturnRefundConflict implements Exception {
  const ReturnRefundConflict();
}

/// Application operations; transport, RPC names and parsing stay in Data.
abstract interface class PurchaseReturnRepository {
  /// [cancelled] completes normally when the caller abandons this read.
  Future<PaginatedResult<PurchaseReturn>> list(
    ReturnQuery query,
    ReturnAccess access, {
    Future<void>? cancelled,
  });
  Future<int?> count(ReturnQuery query, ReturnAccess access);
  Future<PurchaseReturn> detail(int id, ReturnAccess access);
  Future<PaginatedResult<ReturnInvoiceOption>> invoiceOptions(
    ReturnAccess access, {
    int? warehouse,
    int? variant,
    String search = '',
    int page = 1,
  });
  Future<ReturnInvoice> invoice(int id, ReturnAccess access);
  Future<List<ReturnLine>> lines(PurchaseReturn record, ReturnAccess access);
  Future<List<PurchaseReturn>> forInvoice(int invoice, ReturnAccess access);
  Future<Map<int, Decimal>> stock(
    ReturnInvoice invoice,
    int warehouse,
    ReturnAccess access,
  );
  Future<ReturnQuote> quote(PurchaseReturn record, ReturnAccess access);
  Future<bool> availableForPost(PurchaseReturn record, ReturnAccess access);
  Future<ReturnRefund> reserve(PurchaseReturn record, ReturnAccess access);
  Future<int?> findRequest(String request, int branch, ReturnAccess access);
  Future<ReturnRefund?> refund(PurchaseReturn record, ReturnAccess access);
  Future<int> save(
    ReturnDraft draft,
    ReturnInvoice invoice,
    ReturnAccess access, {
    PurchaseReturn? record,
  });
  Future<void> checkRefundService(PurchaseReturn record, ReturnAccess access);
  Future<void> link(
    PurchaseReturn record,
    ReturnRefund refund,
    ReturnAccess access,
  );
  Future<void> post(PurchaseReturn record, ReturnAccess access);
}

abstract interface class ReturnRecovery {
  Future<void> acknowledgeReturn(ReturnInvoice invoice, String request);

  Future<(ReturnDraft, int?)?> pendingReturn(ReturnInvoice invoice, ReturnAccess access);
}
