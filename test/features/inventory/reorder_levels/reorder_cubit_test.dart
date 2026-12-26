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
  final upserted=<int>[],deleted=<int>[];
  @override
  Future<Either<Failure,PaginatedResult<ReorderLevel>>> list(ReorderQuery q,ReorderScope scope,{CancelToken? token})async=>
    Right(PaginatedResult(items:[row(id:q.page,warehouse:q.warehouse!)],totalCount:50,currentPage:q.page,totalPages:2));
  @override
  Future<Either<Failure,Unit>> upsert(int warehouse,List<LevelEdit> edits,ReorderScope scope)async{
    upserted.addAll(edits.map((e)=>e.variantId));return const Right(unit);
  }
  @override
  Future<Either<Failure,Unit>> delete(int warehouse,List<int> ids,ReorderScope scope)async{
    if(failDelete)return const Left(PermissionFailure());
    deleted.addAll(ids);return const Right(unit);
  }
}
void main(){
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
