import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/data/org_remote.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
class OrgRepositoryImpl implements OrgRepository {
 const OrgRepositoryImpl(this.remote); final OrgRemote remote;
 @override Future<Either<Failure,PaginatedResult<Branch>>> branches({required String search,required int page}) async {final r=await remote.branches(search:search,page:page);return r.when(success:(v)=>Right(PaginatedResult(items:v.items,totalCount:v.totalCount,currentPage:v.currentPage,totalPages:v.totalPages)),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,PaginatedResult<Warehouse>>> warehouses({required String search,required int page,required bool includeCentral}) async {final r=await remote.warehouses(search:search,page:page,includeCentral:includeCentral);return r.when(success:(v)=>Right(PaginatedResult(items:v.items,totalCount:v.totalCount,currentPage:v.currentPage,totalPages:v.totalPages)),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,Branch>> createBranch(BranchDraft d) async {final r=await remote.createBranch(d);return r.when(success:(v)=>Right<Failure,Branch>(v),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,Warehouse>> createWarehouse(WarehouseDraft d) async {if(!d.isValid)return Left(ExceptionMapper.map(ArgumentError('Invalid warehouse')));final r=await remote.createWarehouse(d);return r.when(success:(v)=>Right<Failure,Warehouse>(v),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,Unit>> branchActive(int id,bool active) async {final r=await remote.branchActive(id,active);return r.when(success:(_)=>const Right<Failure,Unit>(unit),failure:(e)=>Left(ExceptionMapper.map(e)));}
 @override Future<Either<Failure,Unit>> warehouseActive(int id,bool active) async {final r=await remote.warehouseActive(id,active);return r.when(success:(_)=>const Right<Failure,Unit>(unit),failure:(e)=>Left(ExceptionMapper.map(e)));}
}
