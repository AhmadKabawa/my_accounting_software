import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
enum PurchaseInvoiceStatusFilter { all, draft, posted, unpaid, partial, paid }
enum PurchaseInvoiceSortField { invoiceDate('invoice_date'), dueDate('due_date'), invoiceNumber('invoice_number'), totalAmount('total_amount'); const PurchaseInvoiceSortField(this.column); final String column; }
class PurchaseInvoiceListQuery implements PagedQuery<PurchaseInvoiceListQuery> {
 const PurchaseInvoiceListQuery({this.search='',this.status=PurchaseInvoiceStatusFilter.all,this.supplierId,this.branchId,this.dateFrom,this.dateTo,this.sortField=PurchaseInvoiceSortField.invoiceDate,this.sortAscending=false,this.page=1,this.pageSize=25});
 @override final String search;final PurchaseInvoiceStatusFilter status;final int? supplierId;final int? branchId;final DateTime? dateFrom;final DateTime? dateTo;final PurchaseInvoiceSortField sortField;final bool sortAscending;@override final int page;@override final int pageSize;
 @override bool get hasActiveFilters=>search.isNotEmpty||status!=PurchaseInvoiceStatusFilter.all||supplierId!=null||branchId!=null||dateFrom!=null||dateTo!=null;
 @override PurchaseInvoiceListQuery withSearch(String v)=>copyWith(search:v,page:1);
 @override PurchaseInvoiceListQuery withPage(int v)=>copyWith(page:v);
 @override PurchaseInvoiceListQuery cleared()=>PurchaseInvoiceListQuery(pageSize:pageSize,sortField:sortField,sortAscending:sortAscending);
 PurchaseInvoiceListQuery withSort(PurchaseInvoiceSortField f,bool a)=>copyWith(sortField:f,sortAscending:a,page:1);
 PurchaseInvoiceListQuery copyWith({String? search,PurchaseInvoiceStatusFilter? status,int? supplierId,bool clearSupplier=false,int? branchId,bool clearBranch=false,DateTime? dateFrom,bool clearDateFrom=false,DateTime? dateTo,bool clearDateTo=false,PurchaseInvoiceSortField? sortField,bool? sortAscending,int? page,int? pageSize})=>PurchaseInvoiceListQuery(search:search??this.search,status:status??this.status,supplierId:clearSupplier?null:supplierId??this.supplierId,branchId:clearBranch?null:branchId??this.branchId,dateFrom:clearDateFrom?null:dateFrom??this.dateFrom,dateTo:clearDateTo?null:dateTo??this.dateTo,sortField:sortField??this.sortField,sortAscending:sortAscending??this.sortAscending,page:page??this.page,pageSize:pageSize??this.pageSize);
}
