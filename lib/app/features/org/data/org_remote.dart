import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';

class OrgRemote {
 const OrgRemote(this.api); final IApiClient api;
 static const _branches=AppEndpoint('/rest/v1/branches'), _warehouses=AppEndpoint('/rest/v1/warehouses');
 Future<ApiResult<PaginatedResult<Branch>>> branches({required String search,required int page}) {
  final q=PostgrestValue.escapeLike(search.trim());
  return api.getPaginated<Branch>(_branches,fromJson:_branch,page:page,limit:25,parser:PaginatedParserPresets.supabase,queryParameters:{'select':'id,code,name,address,phone,is_active','order':'name.asc.nullslast,id.asc',if(q.isNotEmpty)'or':'(name.ilike."*$q*",code.ilike."*$q*")'});
 }
 Future<ApiResult<PaginatedResult<Warehouse>>> warehouses({required String search,required int page,required bool includeCentral}) {
  final q=PostgrestValue.escapeLike(search.trim());
  return api.getPaginated<Warehouse>(_warehouses,fromJson:_warehouse,page:page,limit:25,parser:PaginatedParserPresets.supabase,queryParameters:{'select':'id,branch_id,code,name,warehouse_type,is_sellable,is_online_fulfillment,address,is_active','order':'branch_id.asc.nullslast,name.asc.nullslast,id.asc',if(!includeCentral)'branch_id':'not.is.null',if(q.isNotEmpty)'or':'(name.ilike."*$q*",code.ilike."*$q*")'});
 }
 Future<ApiResult<Branch>> createBranch(BranchDraft d)=>api.post<Branch>(_branches,data:d.toJson(),options:Options(headers:{'Prefer':'return=representation'}),fromJsonList:(rows)=>PostgrestValue.single(rows,_branch,what:'branch'));
 Future<ApiResult<Warehouse>> createWarehouse(WarehouseDraft d)=>api.post<Warehouse>(_warehouses,data:d.toJson(),options:Options(headers:{'Prefer':'return=representation'}),fromJsonList:(rows)=>PostgrestValue.single(rows,_warehouse,what:'warehouse'));
 Future<ApiResult<Unit>> branchActive(int id,bool active)=>api.patch<Unit>(_branches,queryParameters:{'id':'eq.$id'},data:{'is_active':active},options:Options(headers:{'Prefer':'return=minimal'}),fromJson:(_)=>unit);
 Future<ApiResult<Unit>> warehouseActive(int id,bool active)=>api.patch<Unit>(_warehouses,queryParameters:{'id':'eq.$id'},data:{'is_active':active},options:Options(headers:{'Prefer':'return=minimal'}),fromJson:(_)=>unit);
 Branch _branch(Map<String,dynamic> j){if(j['id'] is! int||j['code'] is! String||j['name'] is! String)throw const FormatException('Invalid branch');return Branch(id:j['id'] as int,code:j['code'] as String,name:j['name'] as String,address:j['address'] as String?,phone:j['phone'] as String?,isActive:j['is_active'] as bool? ?? true);}
 Warehouse _warehouse(Map<String,dynamic> j){if(j['id'] is! int||(j['branch_id']!=null&&j['branch_id'] is! int)||j['code'] is! String||j['name'] is! String)throw const FormatException('Invalid warehouse');final t=WarehouseType.parse(j['warehouse_type'] as String?);return Warehouse(id:j['id'] as int,branchId:j['branch_id'] as int?,code:j['code'] as String,name:j['name'] as String,type:t,isSellable:t.forcedNonSellable?false:j['is_sellable'] as bool? ?? true,isOnlineFulfillment:j['is_online_fulfillment'] as bool? ?? false,isActive:j['is_active'] as bool? ?? true,address:j['address'] as String?);}
}
