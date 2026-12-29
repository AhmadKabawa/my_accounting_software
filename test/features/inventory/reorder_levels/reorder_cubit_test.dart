import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/data/reorder_repository.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_level.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_query.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_cubit.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_draft.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'reorder_fixtures.dart';

class _Access extends Mock implements AccessRepository{}
class _Api extends Fake implements IApiClient{}
class _Repository extends ReorderRepository {
  _Repository():super(_Api());
  bool failDelete=true;
  bool failCount = false;
  Completer<Either<Failure,Unit>>? pendingUpsert;
  Completer<Either<Failure,Unit>>? pendingDelete;
  final deleteRequests = <List<int>>[];
  Completer<int?>? pendingConfigured;
  final countQueries = <ReorderQuery>[];
  @override
  Future<int?> count(ReorderQuery q, ReorderScope scope) async {
    countQueries.add(q);
    if (q.status == ReorderStatus.configured && pendingConfigured != null) {
      return pendingConfigured!.future;
    }
    if (q.status == ReorderStatus.low && failCount) return null;
    return q.status!.index + 1;
  }
  final upserted=<int>[],deleted=<int>[];
  @override
  Future<Either<Failure,PaginatedResult<ReorderLevel>>> list(ReorderQuery q,ReorderScope scope,{CancelToken? token})async=>
    Right(PaginatedResult(items:[row(id:q.page,warehouse:q.warehouse!)],totalCount:50,currentPage:q.page,totalPages:2));
  @override
  Future<Either<Failure,Unit>> upsert(int warehouse,List<LevelEdit> edits,ReorderScope scope)async{
    final result=await (pendingUpsert?.future??Future.value(const Right<Failure,Unit>(unit)));
    if(result.isRight())upserted.addAll(edits.map((e)=>e.variantId));
    return result;
  }
  @override
  Future<Either<Failure,Unit>> delete(int warehouse,List<int> ids,ReorderScope scope)async{
    deleteRequests.add(List.of(ids));
    if(failDelete)return const Left(PermissionFailure());
    final result=await (pendingDelete?.future??Future.value(const Right<Failure,Unit>(unit)));
    if(result.isRight())deleted.addAll(ids);
    return result;
  }
}
void main(){
  test('a product context pins stats and blocks a warehouse-wide copy', () async {
    final api = _Access();
    when(api.getMyAccess).thenAnswer((_) async => Right(fixtureScope().snapshot!));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(api));
    await access.load();
    final repository = _Repository(), draft = ReorderDraft();
    final cubit = ReorderCubit(repository, access, FlashMessages(), draft, 1, product: 40);
    addTearDown(() async { await cubit.close(); draft.dispose(); await access.close(); });

    await cubit.load();
    expect(cubit.canWrite, isTrue);
    expect(cubit.currentRows, isTrue);
    expect(cubit.canCopyWarehouseLevels, isFalse);
    expect((await cubit.copyPreview(2, replace: false)).isLeft(), isTrue);
    await cubit.setWarehouse(4);
    await cubit.stats(cubit.state.query);
    expect(cubit.state.query.product, 40);
    expect(repository.countQueries, hasLength(4));
    expect(repository.countQueries.every((q) => q.product == 40 && q.warehouse == 4), isTrue);
  });


  test('reorder counts share the same scoped snapshot across presentation changes', () async {
    final api = _Access();
    when(api.getMyAccess).thenAnswer((_) async => Right(fixtureScope().snapshot!));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(api));
    await access.load();
    final repository = _Repository(), draft = ReorderDraft();
    final cubit = ReorderCubit(repository, access, FlashMessages(), draft, 1);
    addTearDown(() async { await cubit.close(); draft.dispose(); await access.close(); });

    await cubit.load();
    final first = cubit.stats(cubit.state.query);
    final concurrent = cubit.stats(cubit.state.query);
    expect(concurrent, same(first));
    expect(await first, [1, 2, 3, 4]);
    expect(repository.countQueries.length, 4);
    final key = cubit.statsRequestKey;
    await cubit.setPage(2);
    await cubit.setQuery(cubit.state.query.change(sort: ReorderSort.available, ascending: false, pageSize: 50));
    await cubit.setQuery(cubit.state.query.change(status: ReorderStatus.low));
    expect(cubit.statsRequestKey, key);
    expect(await cubit.stats(cubit.state.query), [1, 2, 3, 4]);
    expect(repository.countQueries.length, 4);

    await cubit.setQuery(cubit.state.query.change(category: 9));
    expect(await cubit.stats(cubit.state.query), [1, 2, 3, 4]);
    expect(repository.countQueries.length, 8);
    expect(repository.countQueries.skip(4).every((q) => q.category == 9 && q.page == 1 && q.pageSize == 1), isTrue);
    await cubit.refresh();
    expect(await cubit.stats(cubit.state.query), [1, 2, 3, 4]);
    expect(repository.countQueries.length, 12);
    await cubit.setWarehouse(4);
    expect(await cubit.stats(cubit.state.query), [1, 2, 3, 4]);
    expect(repository.countQueries.length, 16);
    expect(repository.countQueries.skip(12).every((q) => q.warehouse == 4), isTrue);
  });

  test('failed metric stays unknown and refresh replaces the snapshot', () async {
    final api = _Access();
    when(api.getMyAccess).thenAnswer((_) async => Right(fixtureScope().snapshot!));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(api));
    await access.load();
    final repository = _Repository()..failCount = true;
    final draft = ReorderDraft();
    final cubit = ReorderCubit(repository, access, FlashMessages(), draft, 1);
    addTearDown(() async { await cubit.close(); draft.dispose(); await access.close(); });

    await cubit.load();
    expect(await cubit.stats(cubit.state.query), [1, null, 3, 4]);
    repository.failCount = false;
    await cubit.refresh();
    expect(await cubit.stats(cubit.state.query), [1, 2, 3, 4]);
    expect(repository.countQueries.length, 8);

    cubit.edit(row(), minimum: '0');
    await cubit.save();
    expect(await cubit.stats(cubit.state.query), [1, 2, 3, 4]);
    expect(repository.countQueries.length, 12);
  });

  test('late count responses cannot overwrite a newer filter or denied scope', () async {
    final api = _Access();
    when(api.getMyAccess).thenAnswer((_) async => Right(fixtureScope().snapshot!));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(api));
    await access.load();
    final repository = _Repository(), draft = ReorderDraft();
    final cubit = ReorderCubit(repository, access, FlashMessages(), draft, 1);
    addTearDown(() async { await cubit.close(); draft.dispose(); await access.close(); });

    final old = Completer<int?>();
    repository.pendingConfigured = old;
    final previous = cubit.stats(cubit.state.query);
    repository.pendingConfigured = null;
    await cubit.setQuery(cubit.state.query.change(color: 9));
    expect(await cubit.stats(cubit.state.query), [1, 2, 3, 4]);
    old.complete(99);
    expect(await previous, [null, null, null, null]);

    final pending = Completer<int?>();
    repository.pendingConfigured = pending;
    await cubit.refresh();
    final denied = cubit.stats(cubit.state.query);
    when(api.getMyAccess).thenAnswer((_) async => Right(fixtureScope(read: false).snapshot!));
    await access.load();
    pending.complete(99);
    expect(await denied, [null, null, null, null]);
    expect(await cubit.stats(cubit.state.query), [null, null, null, null]);
    expect(repository.countQueries.length, 12);
  });

  test('branch switch during upsert stops remaining deletes even when write is allowed', () async {
    final api = _Access();
    when(api.getMyAccess).thenAnswer((_) async => Right(fixtureScope().snapshot!));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(api));
    await access.load(preferredBranchId: 10);
    final repository = _Repository()..failDelete = false;
    final draft = ReorderDraft(), messages = FlashMessages();
    final cubit = ReorderCubit(repository, access, messages, draft, 1);
    addTearDown(() async { await cubit.close(); draft.dispose(); await access.close(); });
    await cubit.load();
    cubit.edit(row(), minimum: '0');
    cubit.edit(row(id: 2), minimum: '', reorder: '');
    final pending = Completer<Either<Failure,Unit>>();
    repository.pendingUpsert = pending;
    final saving = cubit.save();
    expect(draft.busy, isTrue);
    await access.selectBranch(20);
    expect(cubit.canWrite, isTrue);
    pending.complete(const Right(unit));
    await saving;
    expect(repository.upserted, [1]);
    expect(repository.deleteRequests, isEmpty);
    expect(draft.edits.single.variantId, 2);
    expect(draft.busy, isFalse);
    final keys = <Object>[];
    final cancel = messages.listen((message) => keys.add(message.key));
    cancel();
    expect(keys, contains(ReorderKeys.partial));
    expect(keys, isNot(contains(ReorderKeys.saved)));
  });

  test('A-B-A access change during a delete batch stops the next batch', () async {
    final api = _Access();
    when(api.getMyAccess).thenAnswer((_) async => Right(fixtureScope().snapshot!));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(api));
    await access.load(preferredBranchId: 10);
    final repository = _Repository()..failDelete = false;
    final draft = ReorderDraft(), messages = FlashMessages();
    final cubit = ReorderCubit(repository, access, messages, draft, 1);
    addTearDown(() async { await cubit.close(); draft.dispose(); await access.close(); });
    await cubit.load();
    draft.stage(List.generate(101, (i) => LevelEdit.fromRow(row(id: i + 1))..minText = ''..reorderText = ''));
    final pending = Completer<Either<Failure,Unit>>();
    repository.pendingDelete = pending;
    final saving = cubit.save();
    await Future<void>.delayed(Duration.zero);
    expect(repository.deleteRequests.single.length, 100);
    await access.selectBranch(20);
    await access.selectBranch(10);
    expect(cubit.canWrite, isTrue);
    pending.complete(const Right(unit));
    await saving;
    expect(repository.deleteRequests.length, 1);
    expect(repository.deleted.length, 100);
    expect(draft.edits.single.variantId, 101);
    final keys = <Object>[];
    final cancel = messages.listen((message) => keys.add(message.key));
    cancel();
    expect(keys, contains(ReorderKeys.partial));
    expect(keys, isNot(contains(ReorderKeys.saved)));
  });

  test('paging/filtering preserve draft; partial save retains only deletion and retry',()async{
    final api=_Access();
    when(api.getMyAccess).thenAnswer((_)async=>Right(fixtureScope().snapshot!));
    final access=AccessCubit(getMyAccess:GetMyAccessUseCase(api));await access.load();
    final repository=_Repository(),draft=ReorderDraft();
    final cubit=ReorderCubit(repository,access,FlashMessages(),draft,1);
    addTearDown(()async{await cubit.close();draft.dispose();await access.close();});
    await cubit.load();
    cubit.edit(row(),minimum:'0');
    await cubit.setPage(2);
    cubit.edit(row(id:2),minimum:'',reorder:'');
    await cubit.setQuery(cubit.state.query.change(status:ReorderStatus.low));
    expect(draft.edits.map((e)=>e.variantId),[1,2]);
    await cubit.setWarehouse(4);
    expect(cubit.warehouse,1);
    await cubit.save();
    expect(repository.upserted,[1]);expect(draft.edits.single.variantId,2);
    repository.failDelete=false;
    await cubit.save();
    expect(repository.upserted,[1]);expect(repository.deleted,[2]);expect(draft.dirty,isFalse);
    await cubit.setWarehouse(4);expect(cubit.warehouse,4);
  });
}
