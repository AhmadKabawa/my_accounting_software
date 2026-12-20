import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum FinanceMasterKind { expenseCategory, paymentReason }
enum FinanceMasterSort { name, code }
class FinanceMasterRow extends Equatable {
  const FinanceMasterRow({required this.id,required this.kind,required this.name,required this.active,this.code,this.glAccountId,this.glCode,this.appliesTo,this.paymentType});
  final int id; final FinanceMasterKind kind; final String name; final bool active;
  final String? code; final int? glAccountId; final String? glCode; final String? appliesTo; final String? paymentType;
  @override List<Object?> get props=>[id,kind,name,active,code,glAccountId,glCode,appliesTo,paymentType];
}
class FinanceMasterDraft {
  const FinanceMasterDraft({required this.kind,required this.name,this.code,this.glAccountId,this.appliesTo,this.paymentType});
  final FinanceMasterKind kind; final String name; final String? code; final int? glAccountId; final String? appliesTo; final String? paymentType;
  bool get valid {
    if(name.trim().isEmpty)return false;
    if(kind==FinanceMasterKind.expenseCategory)return name.trim().length<=100&&(code?.trim().length??0)<=50;
    const a={'PAYMENT','EXPENSE','ADJUSTMENT'};
    const p={'SUPPLIER_PAYMENT','CUSTOMER_RECEIPT','EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION','REFUND'};
    return name.trim().length<=150&&code!=null&&code!.trim().isNotEmpty&&code!.trim().length<=50&&a.contains(appliesTo)&&(paymentType==null||p.contains(paymentType));
  }
  Map<String,Object?> get json=>{'name':name.trim(),'code':kind==FinanceMasterKind.expenseCategory&&(code?.trim().isEmpty??true)?null:code?.trim(),'gl_account_id':glAccountId,
    if(kind==FinanceMasterKind.paymentReason)'applies_to':appliesTo,if(kind==FinanceMasterKind.paymentReason)'payment_type':paymentType};
}
class FinanceMasterQuery extends Equatable implements PagedQuery<FinanceMasterQuery>{
  const FinanceMasterQuery({this.kind=FinanceMasterKind.expenseCategory,this.search='',this.page=1,this.pageSize=25,this.sort=const SortCriteria.single(FinanceMasterSort.name)});
  final FinanceMasterKind kind; @override final String search; @override final int page; @override final int pageSize; final SortCriteria<FinanceMasterSort> sort;
  FinanceMasterQuery copyWith({FinanceMasterKind? kind,String? search,int? page,int? pageSize,SortCriteria<FinanceMasterSort>? sort})=>FinanceMasterQuery(kind:kind??this.kind,search:search??this.search,page:page??this.page,pageSize:pageSize??this.pageSize,sort:sort??this.sort);
  @override bool get hasActiveFilters=>search.isNotEmpty;
  @override FinanceMasterQuery withSearch(String v)=>copyWith(search:v,page:1);
  @override FinanceMasterQuery withPage(int v)=>copyWith(page:v);
  @override FinanceMasterQuery cleared()=>copyWith(search:'',page:1);
  @override List<Object?> get props=>[kind,search,page,pageSize,sort];
}
class FinanceGlAccount {const FinanceGlAccount(this.id,this.code,this.name);final int id;final String code;final String name;}
