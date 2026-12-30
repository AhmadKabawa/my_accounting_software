import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/localization/keys/server_error_keys.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_model.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_save_exception.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_save_failure.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart';

class PurchaseInvoicesRepositoryImpl implements PurchaseInvoicesRepository {
  const PurchaseInvoicesRepositoryImpl(this._remote);
  final PurchaseInvoicesRemoteDataSource _remote;

  @override
  Future<Either<Failure, PaginatedResult<PurchaseInvoice>>> getInvoices(
    PurchaseInvoiceListQuery query,
  ) async {
    final result = await _remote.getInvoices(query);
    return result.when(
      success: (page) => Right(
        PaginatedResult(
          items: page.items.map((model) => model.invoice).toList(),
          totalCount: page.totalCount,
          currentPage: page.currentPage,
          totalPages: page.totalPages,
          isFromCache: page.isFromCache,
          totalIsExact: page.totalIsExact,
        ),
      ),
      failure: (exception) => Left(ExceptionMapper.map(exception)),
    );
  }

  @override
  Future<Either<Failure, PurchaseInvoice>> getInvoice(int id) async =>
      _map(await _remote.getInvoice(id));

  @override
  Future<Either<Failure, PurchaseSupplierDefaults>> getSupplierDefaults(
    int id,
  ) async => (await _remote.getSupplierDefaults(id)).toEither();

  @override
  Future<Either<Failure, ApprovedExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    required DateTime onDate,
  }) async => (await _remote.getLatestApprovedRate(
    fromCurrencyId: fromCurrencyId,
    toCurrencyId: toCurrencyId,
    branchId: branchId,
    onDate: onDate,
  )).toEither();

  @override
  Future<Either<Failure, PurchaseInvoice>> createDraft(
    PurchaseInvoiceDraft draft,
  ) async => _map(await _remote.createDraft(draft));

  @override
  Future<Either<Failure, PurchaseInvoice>> updateDraft(
    int id,
    PurchaseInvoiceDraft draft,
  ) async => _map(await _remote.updateDraft(id, draft));

  @override
  Future<Either<Failure, Unit>> deleteDraft(int id) async =>
      (await _remote.deleteDraft(id)).toEither();

  @override
  Future<Either<Failure, Map<String, Object?>>> postInvoice(int id) async =>
      (await _remote.postInvoice(id)).toEither();

  Either<Failure, PurchaseInvoice> _map(
    ApiResult<PurchaseInvoiceModel> result,
  ) => result.when(
    success: (model) => Right(model.invoice),
    failure: (exception) {
      if (exception is PurchaseInvoiceSaveException) {
        return Left(
          PurchaseInvoiceSaveFailure(
            invoiceId: exception.invoiceId,
            cause: ExceptionMapper.map(exception.cause),
            current: exception.current?.invoice,
            cleanupFailed: exception.cleanupFailed,
          ),
        );
      }
      if (exception is ApiException &&
          exception.errorCode == '23505' &&
          '${exception.message} ${exception.details}'.contains(
            'ux_purchase_inv_supplier_number',
          )) {
        return Left(
          ValidationFailure(
            messageKey: ServerErrorKeys.duplicateSupplierInvoiceNumber,
            statusCode: exception.statusCode,
          ),
        );
      }
      return Left(ExceptionMapper.map(exception));
    },
  );
}
