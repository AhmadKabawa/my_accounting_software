import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
abstract interface class OrgRepository {
 Future<Either<Failure,PaginatedResult<Branch>>> branches({required String search,required int page});
 Future<Either<Failure,PaginatedResult<Warehouse>>> warehouses({required String search,required int page,required bool includeCentral});
 Future<Either<Failure,Branch>> createBranch(BranchDraft draft);
 Future<Either<Failure,Warehouse>> createWarehouse(WarehouseDraft draft);
 Future<Either<Failure,Unit>> branchActive(int id,bool active);
 Future<Either<Failure,Unit>> warehouseActive(int id,bool active);
}
