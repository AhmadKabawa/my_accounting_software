import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../domain/reorder_level.dart';
import '../domain/reorder_query.dart';

typedef ReorderOption = ({int id,String name});
class ReorderRepository {
  const ReorderRepository(this.api,{this.preferences});
  final IApiClient api;
  final StorageService? preferences;
  static const view=AppEndpoint('/rest/v1/v_reorder_levels');
  static const levels=AppEndpoint('/rest/v1/variant_reorder_levels');
  static const fields='warehouse_id,variant_id,product_id,product_name,sku,variant_name,color_name,size_name,'
    'quantity_on_hand:quantity_on_hand::text,quantity_reserved:quantity_reserved::text,'
    'quantity_available:quantity_available::text,quantity_incoming:quantity_incoming::text,'
    'min_quantity:min_quantity::text,reorder_quantity:reorder_quantity::text,below_min,variant_active';

  StorageKey _key(ReorderScope scope,int? branch)=>
      StorageKey('inventory.reorder.warehouse.${scope.snapshot!.userId}.${branch??"all"}');
  Future<int?> defaultWarehouse(ReorderScope scope,int? branch,int? contextWarehouse) async {
    if(contextWarehouse!=null && scope.reads(contextWarehouse))return contextWarehouse;
    if(scope.snapshot==null)return null;
    int? last;
    try{last=await preferences?.read<int>(_key(scope,branch));} on CacheException { /* Optional preference. */ }
    if(last!=null && scope.reads(last))return last;
    return scope.warehouses.where((w)=>w.branchId==branch).firstOrNull?.id??scope.warehouses.firstOrNull?.id;
  }
  Future<void> remember(ReorderScope scope,int? branch,int warehouse) async {
    if(scope.snapshot==null || !scope.reads(warehouse))return;
    try{await preferences?.write<int>(_key(scope,branch),warehouse);} on CacheException { /* Optional preference. */ }
  }

  static Map<String,dynamic> parameters(ReorderQuery q,{bool countOnly=false}) {
    final term=PostgrestValue.escapeLike(q.search.trim());
    final order=switch(q.sort){ReorderSort.product=>'product_name',ReorderSort.available=>'quantity_available',ReorderSort.shortage=>'shortage'};
    return {
      'select':countOnly?'variant_id':fields,'warehouse_id':'eq.${q.warehouse}',
      if(q.product!=null)'product_id':'eq.${q.product}',
      if(term.isNotEmpty) 'or':'(product_name.ilike."*$term*",sku.ilike."*$term*",barcode_search.ilike."*$term*")',
      if(q.category!=null)'category_ids':'cs.{${q.category}}',
      if(q.color!=null)'color_ids':'cs.{${q.color}}',
      if(q.size!=null)'size_id':'eq.${q.size}',
      if(q.status==ReorderStatus.configured||q.status==ReorderStatus.sufficient)'min_quantity':'not.is.null',
      if(q.status==ReorderStatus.missing)'min_quantity':'is.null',
      if(q.status==ReorderStatus.low)'below_min':'eq.true',
      if(q.status==ReorderStatus.sufficient)'below_min':'eq.false',
      if(q.status==ReorderStatus.exhausted)'quantity_available':'lte.0',
      'order':'$order.${q.ascending?"asc":"desc"},variant_id.asc',
    };
  }
  Future<Either<Failure,PaginatedResult<ReorderLevel>>> list(ReorderQuery q,ReorderScope scope,{CancelToken? token}) async {
    if(!scope.can(ReorderScope.read))return const Left(PermissionFailure());
    if(q.warehouse==null||!scope.reads(q.warehouse!))return Right(PaginatedResult(items:const [],totalCount:0,currentPage:q.page,totalPages:1));
    return (await api.getPaginated<ReorderLevel>(view,fromJson:ReorderLevel.fromJson,
      queryParameters:parameters(q),parser:PaginatedParserPresets.supabase,
      page:q.page,limit:q.pageSize,cancelToken:token)).toEither();
  }
  Future<int?> count(ReorderQuery q,ReorderScope scope) async {
    if(q.warehouse==null||!scope.reads(q.warehouse!))return 0;
    return (await api.getPaginated<int>(view,fromJson:(r)=>r['variant_id'] as int,
      queryParameters:parameters(q,countOnly:true),parser:PaginatedParserPresets.supabase,
      page:1,limit:1)).toEither().fold((_)=>null,(r)=>r.totalIsExact?r.totalCount:null);
  }
  Future<Either<Failure,List<T>>> _all<T>(AppEndpoint endpoint,Map<String,dynamic> params,JsonFactory<T> decode) async {
    final values=<T>[];
    for(var page=1;;page++){
      final result=(await api.getPaginated<T>(endpoint,fromJson:decode,queryParameters:params,
        parser:PaginatedParserPresets.supabase,page:page,limit:100)).toEither();
      if(result.isLeft())return result.fold((f)=>Left(f),(_)=>throw StateError('unreachable'));
      final data=result.getOrElse(()=>throw StateError('unreachable'));
      values.addAll(data.items);
      if(!data.hasNextPage)return Right(values);
    }
  }
  Future<Either<Failure,List<ReorderOption>>> options(String table,ReorderScope scope) async {
    if(!scope.can(ReorderScope.read)||!const ['categories','colors','sizes'].contains(table))return const Left(PermissionFailure());
    return _all(AppEndpoint('/rest/v1/$table'),{'select':'id,name','order':'name.asc,id.asc'},
      (j)=>(id:j['id'] as int,name:j['name'] as String));
  }
  Future<Either<Failure,List<StoredLevel>>> stored(int warehouse,ReorderScope scope) async {
    if(!scope.reads(warehouse))return const Left(PermissionFailure());
    return _all(levels,{'select':'variant_id,min_quantity:min_quantity::text,reorder_quantity:reorder_quantity::text',
      'warehouse_id':'eq.$warehouse','order':'variant_id.asc'},StoredLevel.fromJson);
  }
  Future<Either<Failure,Unit>> upsert(int warehouse,List<LevelEdit> edits,ReorderScope scope) async {
    if(!scope.writes(warehouse))return const Left(PermissionFailure());
    if(edits.any((e)=>!e.valid||e.min.empty))return const Left(ValidationFailure());
    if(edits.isEmpty)return const Right(unit);
    return (await api.post<Unit>(levels,data:[for(final edit in edits)edit.payload(warehouse)],
      queryParameters:{'on_conflict':'variant_id,warehouse_id'},
      options:Options(headers:{'Prefer':'resolution=merge-duplicates,return=minimal'}))).toEither();
  }
  Future<Either<Failure,Unit>> delete(int warehouse,List<int> ids,ReorderScope scope) async {
    if(!scope.writes(warehouse))return const Left(PermissionFailure());
    if(ids.isEmpty)return const Right(unit);
    return (await api.delete(levels,queryParameters:{'warehouse_id':'eq.$warehouse','variant_id':'in.(${ids.join(",")})'})).toEither();
  }
}
