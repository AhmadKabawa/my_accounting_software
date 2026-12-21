import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashboxes_remote.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_failure_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';

class CashboxesRepositoryImpl implements CashboxesRepository {
  const CashboxesRepositoryImpl(this.remote);
  final CashboxesRemote remote;

  Future<Either<Failure, T>> _read<T>(
    Future<ApiResult<T>> request,
  ) async => (await request).when(
    success: (value) => Right<Failure, T>(value),
    failure: (error) => Left<Failure, T>(
      error is ApiException && error.errorCode == '23505'
          ? const ValidationFailure(messageKey: CashboxesFailureKeys.duplicate)
          : ExceptionMapper.map(error),
    ),
  );

  @override
  Future<Either<Failure, Cashbox?>> byId(int id) async {
    if (id <= 0) return const Left(ValidationFailure());
    final result = await _read(remote.byId(id));
    return result.map((page) => page.items.isEmpty ? null : page.items.first);
  }

  @override
  Future<Either<Failure, PaginatedResult<Cashbox>>> cashboxes(
    CashboxQuery query,
  ) => _read(remote.cashboxes(query));

  @override
  Future<Either<Failure, PaginatedResult<CashboxCurrency>>> currencies(
    int cashboxId,
    CashboxQuery query,
  ) async {
    if (cashboxId <= 0) return const Left(ValidationFailure());
    return _read(remote.currencies(cashboxId, query));
  }

  @override
  Future<Either<Failure, Cashbox>> save(
    CashboxDraft draft, {
    Cashbox? original,
  }) async {
    if (!draft.isValid) return const Left(ValidationFailure());
    if (original != null && original.draft.branchId != draft.branchId) {
      return const Left(ValidationFailure(
        messageKey: CashboxesFailureKeys.immutableBranch,
      ));
    }
    return _read(remote.save(draft, original));
  }

  @override
  Future<Either<Failure, Cashbox>> setActive(Cashbox row, bool active) =>
      _read(remote.setActive(row, active));

  @override
  Future<Either<Failure, CashboxCurrency>> addCurrency(
    int cashboxId,
    int currencyId,
  ) async {
    if (cashboxId <= 0 || currencyId <= 0) {
      return const Left(ValidationFailure());
    }
    return _read(remote.addCurrency(cashboxId, currencyId));
  }

  @override
  Future<Either<Failure, CashboxCurrency>> setCurrencyActive(
    CashboxCurrency account,
    bool active,
  ) => _read(remote.setCurrencyActive(account, active));

  @override
  Future<Either<Failure, PaginatedResult<CashboxReference>>> references(
    CashboxReferenceKind kind,
    String search,
    int page, {
    List<int>? branchIds,
  }) async {
    if (page < 1) return const Left(ValidationFailure());
    if (kind == CashboxReferenceKind.branch) {
      if (branchIds == null) return const Left(PermissionFailure());
      if (branchIds.isEmpty) {
        return Right(PaginatedResult(
          items: const [], totalCount: 0, currentPage: page, totalPages: 0,
        ));
      }
    }
    return _read(remote.references(
      kind, search, page,
      branchIds: kind == CashboxReferenceKind.branch ? branchIds : null,
    ));
  }
}

