import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/data/org_remote.dart';
import 'package:accounting_software/app/features/org/domain/org_failure_keys.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';

class OrgRepositoryImpl implements OrgRepository {
  const OrgRepositoryImpl(this.remote);

  final OrgRemote remote;

  Future<Either<Failure, T>> _result<T>(Future<ApiResult<T>> request) async =>
      (await request).when(
        success: (value) => Right<Failure, T>(value),
        failure: (error) => Left<Failure, T>(_map(error)),
      );

  Failure _map(AppException error) {
    if (error is ApiException && error.errorCode == '23505') {
      return const ValidationFailure(messageKey: OrgFailureKeys.duplicateCode);
    }
    return ExceptionMapper.map(error);
  }

  @override
  Future<Either<Failure, PaginatedResult<Branch>>> branches(
    OrgQuery query, {
    int? branchId,
  }) => _result(remote.branches(query, branchId: branchId));

  @override
  Future<Either<Failure, PaginatedResult<Warehouse>>> warehouses(
    OrgQuery query, {
    required int? branchId,
  }) => _result(remote.warehouses(query, branchId: branchId));

  @override
  Future<Either<Failure, Branch>> createBranch(BranchDraft draft) async =>
      draft.isValid
      ? _result(remote.createBranch(draft))
      : const Left(ValidationFailure());

  @override
  Future<Either<Failure, Branch>> updateBranch(
    int id,
    BranchDraft draft,
  ) async => draft.isValid
      ? _result(remote.updateBranch(id, draft))
      : const Left(ValidationFailure());

  @override
  Future<Either<Failure, Warehouse>> createWarehouse(
    WarehouseDraft draft,
  ) async => draft.isValid
      ? _result(remote.createWarehouse(draft))
      : const Left(ValidationFailure());

  @override
  Future<Either<Failure, Warehouse>> updateWarehouse(
    int id,
    WarehouseDraft draft,
  ) async => draft.isValid
      ? _result(remote.updateWarehouse(id, draft))
      : const Left(ValidationFailure());

  @override
  Future<Either<Failure, Unit>> branchActive(int id, bool active) =>
      _result(remote.branchActive(id, active));

  @override
  Future<Either<Failure, Unit>> warehouseActive(int id, bool active) =>
      _result(remote.warehouseActive(id, active));

  @override
  Future<Either<Failure, int>> activeDamagedCount(int branchId) =>
      warehouseCount(
        branchId: branchId,
        type: WarehouseType.damaged,
        active: true,
      );

  @override
  Future<Either<Failure, int>> warehouseCount({
    required int? branchId,
    WarehouseType? type,
    bool? active,
  }) async => (await _result(
    remote.warehouseCount(branchId: branchId, type: type, active: active),
  )).map((result) => result.totalCount);
}
