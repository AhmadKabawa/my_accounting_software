import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';

abstract interface class OrgRepository {
  Future<Either<Failure, PaginatedResult<Branch>>> branches(
    OrgQuery query, {
    int? branchId,
  });

  /// Null branchId is explicitly the central (unassigned) scope.
  Future<Either<Failure, PaginatedResult<Warehouse>>> warehouses(
    OrgQuery query, {
    required int? branchId,
  });

  Future<Either<Failure, Branch>> createBranch(BranchDraft draft);
  Future<Either<Failure, Branch>> updateBranch(int id, BranchDraft draft);
  Future<Either<Failure, Warehouse>> createWarehouse(WarehouseDraft draft);
  Future<Either<Failure, Warehouse>> updateWarehouse(
    int id,
    WarehouseDraft draft,
  );
  Future<Either<Failure, Unit>> branchActive(int id, bool active);
  Future<Either<Failure, Unit>> warehouseActive(int id, bool active);

  /// Server-side count, never inferred from the visible page.
  Future<Either<Failure, int>> activeDamagedCount(int branchId);

  Future<Either<Failure, int>> warehouseCount({
    required int? branchId,
    WarehouseType? type,
    bool? active,
  });
}
