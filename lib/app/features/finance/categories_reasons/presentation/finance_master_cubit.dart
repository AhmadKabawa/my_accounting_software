import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';

class FinanceMasterCubit extends PagedListCubit<FinanceMasterRow,FinanceMasterQuery,PagedMutationKind>{
  FinanceMasterCubit(this.repository,this.access,FlashMessages m):super(initialQuery:const FinanceMasterQuery(),flashMessages:m);
  final FinanceMasterRepository repository;final AccessCubit access;
  bool get canManage=>access.state.isReady&&access.canAny([Permissions.finance.manage,Permissions.accounting.manage]);
  @override Future<Either<Failure,PaginatedResult<FinanceMasterRow>>> fetch(FinanceMasterQuery q)=>repository.page(q);
  @override Future<Either<Failure,Unit>> deleteItem(FinanceMasterRow r)async=>const Left(ValidationFailure());
  @override AppKey get deletedMessageKey=>CommonKeys.save;
  @override PagedMutationKind buildMutationEffect(PagedMutationKind k)=>k;
  Future<void> setKind(FinanceMasterKind k)=>applyQueryAndLoad(state.query.copyWith(kind:k,page:1));
  Future<void> setQuery(FinanceMasterQuery q)=>applyQueryAndLoad(q);
  Future<Either<Failure,FinanceMasterRow>> save(FinanceMasterDraft d,{FinanceMasterRow? original})async{
    if(!canManage)return const Left(PermissionFailure());final r=await repository.save(d,original:original);if(!isClosed&&r.isRight())await reloadAfterMutation(original==null?PagedMutationKind.created:PagedMutationKind.updated);return r;
  }
  Future<Either<Failure,Unit>> toggle(FinanceMasterRow r)async{
    if(!canManage)return const Left(PermissionFailure());
    return runMutation(()=>repository.setActive(r,!r.active).then((v)=>v.map((_)=>unit)),kind:PagedMutationKind.statusChanged,successMessage:FinanceMasterKeys.changed,rowId:r.id);
  }
}
