import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_failure_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/data/finance_master_remote.dart';

class FinanceMasterRepositoryImpl implements FinanceMasterRepository{
  FinanceMasterRepositoryImpl(this.remote);final FinanceMasterRemote remote;
  Future<Either<Failure,T>> read<T>(Future<ApiResult<T>> req)async=>(await req).when(success:(v)=>Right<Failure,T>(v),failure:(e)=>Left<Failure,T>(e is ApiException&&e.errorCode=='23505'?const ValidationFailure(messageKey:FinanceMasterFailureKeys.duplicate):ExceptionMapper.map(e)));
  @override Future<Either<Failure,PaginatedResult<FinanceMasterRow>>> page(FinanceMasterQuery q)=>read(remote.page(q));
  @override Future<Either<Failure,List<FinanceGlAccount>>> glAccounts()=>read(remote.glAccounts());
  @override Future<Either<Failure,FinanceMasterRow>> save(FinanceMasterDraft d,{FinanceMasterRow? original})async{
    if(!d.valid)return const Left(ValidationFailure(messageKey:FinanceMasterFailureKeys.invalid));
    if(d.glAccountId!=null){final g=await glAccounts();if(!g.fold((_)=>false,(v)=>v.any((x)=>x.id==d.glAccountId)))return const Left(ValidationFailure(messageKey:FinanceMasterFailureKeys.invalidGl));}
    return read(remote.save(d,original));
  }
  @override Future<Either<Failure,FinanceMasterRow>> setActive(FinanceMasterRow r,bool a)=>read(remote.active(r,a));
  @override Future<Either<Failure,List<FinanceMasterRow>>> paymentReasons({required String appliesTo,String? paymentType})=>read(remote.reasonsFor(appliesTo:appliesTo,paymentType:paymentType));
}
