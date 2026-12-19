import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
enum OrgStatus { initial,loading,ready,failed }
class OrgState extends Equatable {
 const OrgState({this.branchStatus=OrgStatus.initial,this.warehouseStatus=OrgStatus.initial,this.branches,this.warehouses,this.branchSearch='',this.warehouseSearch='',this.branchPage=1,this.warehousePage=1,this.failure,this.saving=false});
 final OrgStatus branchStatus,warehouseStatus; final PaginatedResult<Branch>? branches; final PaginatedResult<Warehouse>? warehouses; final String branchSearch,warehouseSearch; final int branchPage,warehousePage; final Failure? failure; final bool saving;
 OrgState copyWith({OrgStatus? branchStatus,OrgStatus? warehouseStatus,PaginatedResult<Branch>? branches,PaginatedResult<Warehouse>? warehouses,String? branchSearch,String? warehouseSearch,int? branchPage,int? warehousePage,Failure? failure,bool? saving,bool clearFailure=false})=>OrgState(branchStatus:branchStatus??this.branchStatus,warehouseStatus:warehouseStatus??this.warehouseStatus,branches:branches??this.branches,warehouses:warehouses??this.warehouses,branchSearch:branchSearch??this.branchSearch,warehouseSearch:warehouseSearch??this.warehouseSearch,branchPage:branchPage??this.branchPage,warehousePage:warehousePage??this.warehousePage,failure:clearFailure?null:failure??this.failure,saving:saving??this.saving);
 @override List<Object?> get props=>[branchStatus,warehouseStatus,branches,warehouses,branchSearch,warehouseSearch,branchPage,warehousePage,failure,saving];
}
class OrgCubit extends Cubit<OrgState> {
 OrgCubit({required this.repository,required this.includeCentral}):super(const OrgState());
 final OrgRepository repository; final bool includeCentral; Timer? _bt,_wt; int _br=0,_wr=0;
 Future<void> load()=>Future.wait([loadBranches(),loadWarehouses()]).then((_){});
 Future<void> loadBranches({int? page,String? search}) async {final n=++_br,p=page??state.branchPage,q=search??state.branchSearch;emit(state.copyWith(branchStatus:state.branches==null?OrgStatus.loading:state.branchStatus));final r=await repository.branches(search:q,page:p);if(isClosed||n!=_br)return;r.fold((e)=>emit(state.copyWith(branchStatus:OrgStatus.failed,failure:e)),(v)=>emit(state.copyWith(branchStatus:OrgStatus.ready,branches:v,branchPage:p,branchSearch:q,clearFailure:true)));}
 Future<void> loadWarehouses({int? page,String? search}) async {final n=++_wr,p=page??state.warehousePage,q=search??state.warehouseSearch;emit(state.copyWith(warehouseStatus:state.warehouses==null?OrgStatus.loading:state.warehouseStatus));final r=await repository.warehouses(search:q,page:p,includeCentral:includeCentral);if(isClosed||n!=_wr)return;r.fold((e)=>emit(state.copyWith(warehouseStatus:OrgStatus.failed,failure:e)),(v)=>emit(state.copyWith(warehouseStatus:OrgStatus.ready,warehouses:v,warehousePage:p,warehouseSearch:q,clearFailure:true)));}
 void searchBranches(String v){_bt?.cancel();_bt=Timer(const Duration(milliseconds:300),()=>loadBranches(page:1,search:v));}
 void searchWarehouses(String v){_wt?.cancel();_wt=Timer(const Duration(milliseconds:300),()=>loadWarehouses(page:1,search:v));}
 Future<Branch?> createBranch(BranchDraft d) async {emit(state.copyWith(saving:true,clearFailure:true));final r=await repository.createBranch(d);if(isClosed)return null;Branch? created;r.fold((e)=>emit(state.copyWith(saving:false,failure:e)),(branch)=>{created=branch;emit(state.copyWith(saving:false))});if(created!=null)await loadBranches(page:1);return created;}
 Future<bool> createWarehouse(WarehouseDraft d) async {if(!d.isValid||(d.type==WarehouseType.central&&!includeCentral))return false;emit(state.copyWith(saving:true,clearFailure:true));final r=await repository.createWarehouse(d);if(isClosed)return false;final ok=r.isRight();r.fold((e)=>emit(state.copyWith(saving:false,failure:e)),(_)=>emit(state.copyWith(saving:false)));if(ok)await loadWarehouses(page:1);return ok;}
 Future<void> setBranchActive(Branch b,bool active) async {final r=await repository.branchActive(b.id,active);if(isClosed)return;r.fold((e)=>emit(state.copyWith(failure:e)),(_)=>loadBranches());}
 Future<void> setWarehouseActive(Warehouse w,bool active) async {final r=await repository.warehouseActive(w.id,active);if(isClosed)return;r.fold((e)=>emit(state.copyWith(failure:e)),(_)=>loadWarehouses());}
 @override Future<void> close(){_bt?.cancel();_wt?.cancel();return super.close();}
}
