import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_model.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
class PurchaseInvoicesRepositoryImpl implements PurchaseInvoicesRepository {
 const PurchaseInvoicesRepositoryImpl(this._remote); final PurchaseInvoicesRemoteDataSource _remote;
 @override Future<Either<Failure,PaginatedResult<PurchaseInvoice>>> getInvoices(PurchaseInvoiceListQuery q) async {final r=await _remote.getInvoices(q);return r.when(success:(p)=>Right(PaginatedResult(items:p.items.map((m)=>m.invoice).toList(),totalCount:p.totalCount,currentPage:p.currentPage,totalPages:p.totalPages,isFromCache:p.isFromCache)),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,PurchaseInvoice>> getInvoice(int id) async=>_map(await _remote.getInvoice(id));
 @override Future<Either<Failure,int?>> getSupplierDefaultCurrencyId(int id) async {final r=await _remote.getSupplierDefaultCurrencyId(id);return r.when(success:(v)=>Right(v),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,ApprovedExchangeRate>> getLatestApprovedRate({required int fromCurrencyId,required int toCurrencyId,required DateTime onDate}) async {final r=await _remote.getLatestApprovedRate(fromCurrencyId:fromCurrencyId,toCurrencyId:toCurrencyId,onDate:onDate);return r.when(success:(v)=>Right(v),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,PurchaseInvoice>> createDraft(PurchaseInvoiceDraft d) async=>_map(await _remote.createDraft(d));
 @override Future<Either<Failure,PurchaseInvoice>> updateDraft(int id,PurchaseInvoiceDraft d) async=>_map(await _remote.updateDraft(id,d));
 @override Future<Either<Failure,Unit>> deleteDraft(int id) async=>(await _remote.deleteDraft(id)).toEither();
 @override Future<Either<Failure,Map<String,dynamic>>> postInvoice(int id) async=>(await _remote.postInvoice(id)).toEither();
 Either<Failure,PurchaseInvoice> _map(ApiResult<PurchaseInvoiceModel> r)=>r.when(success:(m)=>Right(m.invoice),failure:(e)=>Left(ExceptionMapper.map(e)));
}
