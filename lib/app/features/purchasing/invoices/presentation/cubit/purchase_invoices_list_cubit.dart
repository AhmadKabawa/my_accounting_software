import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
class PurchaseInvoicesListEffect {const PurchaseInvoicesListEffect(this.kind);final PagedMutationKind kind;}
class PurchaseInvoicesListCubit extends PagedListCubit<PurchaseInvoice,PurchaseInvoiceListQuery,PurchaseInvoicesListEffect>{
 PurchaseInvoicesListCubit({required PurchaseInvoicesRepository repository,required FlashMessages flashMessages}):_repository=repository,super(initialQuery:const PurchaseInvoiceListQuery(page:AppConfig.defaultPage,pageSize:AppConfig.defaultPageSize),flashMessages:flashMessages);
 final PurchaseInvoicesRepository _repository;
 @override Future<Either<Failure,PagedResult<PurchaseInvoice>>> fetch(PurchaseInvoiceListQuery q)=>_repository.getInvoices(q);
 @override Future<Either<Failure,Unit>> deleteItem(PurchaseInvoice item)=>item.isDraft?_repository.deleteDraft(item.id):Future.value(const Left(PermissionFailure(messageKey:PurchasingInvoiceKeys.noDeletePosted)));
 @override Failure? beforeDelete(PurchaseInvoice item)=>item.isDraft?null:const PermissionFailure(messageKey:PurchasingInvoiceKeys.noDeletePosted);
 @override AppKey get deletedMessageKey=>PurchasingInvoiceKeys.deleted;
 @override PurchaseInvoicesListEffect buildMutationEffect(PagedMutationKind kind)=>PurchaseInvoicesListEffect(kind);
 Future<void> setStatus(PurchaseInvoiceStatusFilter v)=>applyQueryAndLoad(state.query.copyWith(status:v,page:1));
 Future<void> setSupplier(int? v)=>applyQueryAndLoad(state.query.copyWith(supplierId:v,clearSupplier:v==null,page:1));
 Future<void> setBranch(int? v)=>applyQueryAndLoad(state.query.copyWith(branchId:v,clearBranch:v==null,page:1));
 Future<void> setDates({DateTime? from,DateTime? to})=>applyQueryAndLoad(state.query.copyWith(dateFrom:from,clearDateFrom:from==null,dateTo:to,clearDateTo:to==null,page:1));
 Future<void> setSort(PurchaseInvoiceSortField f,bool ascending)=>applyQueryAndLoad(state.query.withSort(f,ascending));
 Future<Either<Failure,Unit>> postInvoice(PurchaseInvoice item)=>runMutation(() async {final r=await _repository.postInvoice(item.id);return r.fold((f)=>Left(f),(_)=>const Right(unit));},kind:PagedMutationKind.updated,successMessage:PurchasingInvoiceKeys.postedMessage,flashFailure:true,rowId:item.id);
 Future<void> onSaved({required bool isNew})=>reloadAfterMutation(isNew?PagedMutationKind.created:PagedMutationKind.updated);
}
