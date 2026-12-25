import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart';

abstract interface class PurchaseInvoicesRepository {
  Future<Either<Failure, PaginatedResult<PurchaseInvoice>>> getInvoices(
    PurchaseInvoiceListQuery query,
  );
  Future<Either<Failure, PurchaseInvoice>> getInvoice(int id);
  Future<Either<Failure, PurchaseSupplierDefaults>> getSupplierDefaults(int id);
  Future<Either<Failure, ApprovedExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    required DateTime onDate,
  });
  Future<Either<Failure, PurchaseInvoice>> createDraft(
    PurchaseInvoiceDraft draft,
  );
  Future<Either<Failure, PurchaseInvoice>> updateDraft(
    int id,
    PurchaseInvoiceDraft draft,
  );
  Future<Either<Failure, Unit>> deleteDraft(int id);
  Future<Either<Failure, Map<String, Object?>>> postInvoice(int id);
}
