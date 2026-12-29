import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../data/reorder_repository.dart';
import '../domain/reorder_level.dart';
import '../domain/reorder_query.dart';
import 'reorder_draft.dart';
import 'reorder_keys.dart';

class ReorderCubit extends PagedListCubit<ReorderLevel,ReorderQuery,PagedMutationKind> {
  ReorderCubit(this.repository,this.access,this.messages,this.draft,int? warehouse,{int? product}):
    super(initialQuery:ReorderQuery(warehouse:warehouse,product:product),flashMessages:messages);
  final ReorderRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final ReorderDraft draft;
  ReorderScope get scope=>ReorderScope(access.state.isReady?access.state.snapshot:null);
  int? get warehouse=>state.query.warehouse;
  bool get canWrite=>warehouse!=null&&scope.writes(warehouse!);
  bool get canPurchase=>warehouse!=null&&scope.operates(warehouse!)&&scope.can(ReorderScope.purchase);
  bool get canCopyWarehouseLevels => canWrite && state.query.product == null;
  bool _inCurrentScope(ReorderLevel row) =>
      row.warehouseId == warehouse &&
      (state.query.product == null || row.productId == state.query.product);
  bool get currentRows=>!state.isRefreshing&&state.failure==null&&
      (state.result?.items.every(_inCurrentScope)??false);
  CancelToken? _token;
  int _statsEpoch = 0;
  ({Object key, Future<List<int?>> value})? _statsCache;

  ReorderQuery _statsQuery(ReorderQuery q) => q.change(
    clearStatus: true, page: 1, pageSize: 1,
    sort: ReorderSort.product, ascending: true,
  );

  Object _statsKey(ReorderQuery q) => (
    scope.snapshot, access.state.selectedBranchId, _statsQuery(q), _statsEpoch,
  );

  Object get statsRequestKey => _statsKey(state.query);

  void _invalidateStats() {
    _statsEpoch++;
    _statsCache = null;
  }

  @override
  void applyQuery(ReorderQuery query) {
    if (_statsQuery(query) != _statsQuery(state.query)) _invalidateStats();
    super.applyQuery(query);
  }

  @override
  void searchChanged(String value) {
    if (value != state.query.search) _invalidateStats();
    super.searchChanged(value);
  }

  @override
  Future<void> refresh() {
    _invalidateStats();
    return super.refresh();
  }

  final _optionCache=<String,Future<Either<Failure,List<ReorderOption>>>>{};
  final _labels=<String,Map<int,String>>{};
  String optionLabel(String table,int id)=>_labels[table]?[id]??id.toString();
  Future<Either<Failure,List<ReorderOption>>> options(String table)=>_optionCache.putIfAbsent(table,()async{
    final result=await repository.options(table,scope);
    result.fold((_) {},(rows){_labels[table]={for(final row in rows)row.id:row.name};});
    return result;
  });
  void retryOptions(String table)=>_optionCache.remove(table);
  @override
  Future<Either<Failure,PaginatedResult<ReorderLevel>>> fetch(ReorderQuery q) async {
    _token?.cancel();final token=_token=CancelToken();final before=scope;
    final result=await repository.list(q,before,token:token);
    return before.snapshot==scope.snapshot?result:const Left(PermissionFailure());
  }
  Future<void> setQuery(ReorderQuery q)=>applyQueryAndLoad(q);
  Future<void> setWarehouse(int id) async {
    if(draft.busy||draft.dirty||!scope.reads(id)||id==warehouse)return;
    _invalidateStats();
    selection.clear();
    emit(state.copyWith(query:state.query.change(warehouse:id),clearResult:true,clearFailure:true));
    await repository.remember(scope,access.state.selectedBranchId,id);
    if(!isClosed)await load();
  }
  Future<List<int?>> stats(ReorderQuery q) {
    final before = scope;
    final warehouse = q.warehouse;
    final key = _statsKey(q);
    if (isClosed || !access.state.isReady || warehouse == null ||
        !before.reads(warehouse) || key != statsRequestKey) {
      return Future.value(List<int?>.filled(4, null));
    }
    final existing = _statsCache;
    if (existing != null && existing.key == key) return existing.value;
    final value = _readStats(_statsQuery(q), before, key);
    _statsCache = (key: key, value: value);
    return value;
  }

  Future<List<int?>> _readStats(
    ReorderQuery q, ReorderScope before, Object key,
  ) async {
    final counts = await Future.wait([
      for (final status in [ReorderStatus.configured, ReorderStatus.low,
        ReorderStatus.exhausted, ReorderStatus.missing])
        repository.count(q.change(status: status), before),
    ]);
    return !isClosed && access.state.isReady &&
        key == statsRequestKey && _statsCache?.key == key
        ? counts : List<int?>.filled(4, null);
  }
  void edit(ReorderLevel row,{String? minimum,String? reorder}){
    if(canWrite&&_inCurrentScope(row)&&currentRows)draft.change(row,minimum:minimum,reorder:reorder);
  }
  void bulk(List<ReorderLevel> rows,String min,String order){
    if(!canWrite||!currentRows||draft.busy)return;
    for(final row in rows){edit(row,minimum:min,reorder:order);}
  }
  Future<Either<Failure,LevelCopy>> copyPreview(int source,{required bool replace}) async {
    final target=warehouse;
    final before=scope;
    if(target==null||source==target||!canCopyWarehouseLevels||!before.reads(source)||draft.dirty)return const Left(PermissionFailure());
    final results=await Future.wait([repository.stored(source,before),repository.stored(target,before)]);
    if(isClosed||target!=warehouse||before.snapshot!=scope.snapshot||draft.dirty)return const Left(PermissionFailure());
    return results.first.flatMap((s)=>results.last.map((t)=>LevelCopy.preview(s,t,replace:replace)));
  }
  Future<void> save() async {
    final target=warehouse;
    if(target==null||!canWrite||draft.busy||!draft.dirty||!draft.valid)return;
    final writeAccess=access.state;
    final writeScope=scope;
    // An access refresh or branch switch invalidates this pending operation,
    // even when the final snapshot grants the same warehouse permission.
    bool sameWriteScope()=>!isClosed&&identical(access.state,writeAccess)&&
      target==warehouse&&canWrite;
    final edits=draft.edits;
    final upserts=edits.where((e)=>!e.deletes).toList();
    final deletes=edits.where((e)=>e.deletes).map((e)=>e.variantId).toList();
    draft.setBusy(true);
    var saved=0;
    Failure? failure;
    try{
      final r=sameWriteScope()
        ?await repository.upsert(target,upserts,writeScope)
        :const Left<Failure,Unit>(PermissionFailure());
      if(isClosed)return;
      r.fold((f)=>failure=f,(_){saved+=upserts.length;draft.removeSaved(upserts.map((e)=>e.variantId));});
      if(failure==null&&!sameWriteScope())failure=const PermissionFailure();
      // Separate HTTP mutations: keep the failed part pending; never say all
      // succeeded. Delete bounded batches to avoid URL length limits.
      if(failure==null){
        for(var start=0;start<deletes.length;start+=100){
          final batch=deletes.skip(start).take(100).toList();
          final d=await repository.delete(target,batch,writeScope);
          if(isClosed)return;
          d.fold((f)=>failure=f,(_){saved+=batch.length;draft.removeSaved(batch);});
          if(failure==null&&!sameWriteScope())failure=const PermissionFailure();
          if(failure!=null)break;
        }
      }
      if(failure!=null){
        if(saved>0&&draft.dirty)messages.post(ReorderKeys.partial,MessageType.error);
        messages.post(failure!.messageKey,MessageType.error);
      }else{
        messages.post(ReorderKeys.saved,MessageType.success);
      }
      if(saved>0&&!isClosed){
        _invalidateStats();
        if(sameWriteScope())await reloadAfterMutation(PagedMutationKind.updated);
      }
    }finally{if(!isClosed)draft.setBusy(false);}
  }
  @override
  Future<Either<Failure,Unit>> deleteItem(ReorderLevel item) async=>const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey=>ReorderKeys.saved;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind)=>kind;
  @override
  Future<void> close(){_token?.cancel();return super.close();}
}
