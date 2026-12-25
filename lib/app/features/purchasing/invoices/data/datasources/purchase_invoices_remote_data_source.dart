import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_model.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart';

abstract interface class PurchaseInvoicesRemoteDataSource {
  Future<ApiResult<PaginatedResult<PurchaseInvoiceModel>>> getInvoices(
    PurchaseInvoiceListQuery query,
  );
  Future<ApiResult<PurchaseInvoiceModel>> getInvoice(int id);
  Future<ApiResult<PurchaseSupplierDefaults>> getSupplierDefaults(int id);
  Future<ApiResult<ApprovedExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    required DateTime onDate,
  });
  Future<ApiResult<PurchaseInvoiceModel>> createDraft(
    PurchaseInvoiceDraft draft,
  );
  Future<ApiResult<PurchaseInvoiceModel>> updateDraft(
    int id,
    PurchaseInvoiceDraft draft,
  );
  Future<ApiResult<Unit>> deleteDraft(int id);
  Future<ApiResult<Map<String, Object?>>> postInvoice(int id);
}
