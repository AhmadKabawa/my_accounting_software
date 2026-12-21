import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/banks/data/banks_remote.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_failure_keys.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';

class BanksRepositoryImpl implements BanksRepository {
  const BanksRepositoryImpl(this.remote);
  final BanksRemote remote;

  Future<Either<Failure, T>> _read<T>(
    Future<ApiResult<T>> request,
  ) async => (await request).when(
    success: Right<Failure, T>.new,
    failure: (error) => Left<Failure, T>(
      error is ApiException && error.errorCode == '23505'
          ? const ValidationFailure(messageKey: BanksFailureKeys.duplicate)
          : ExceptionMapper.map(error),
    ),
  );

  @override
  Future<Either<Failure, Bank?>> byId(int id) async {
    if (id <= 0) return const Left(ValidationFailure());
    final result = await _read(remote.byId(id));
    return result.map((page) => page.items.isEmpty ? null : page.items.first);
  }

  @override
  Future<Either<Failure, PaginatedResult<Bank>>> banks(BankQuery query) =>
      _read(remote.banks(query));

  @override
  Future<Either<Failure, PaginatedResult<BankAccount>>> accounts(
    int bankId,
    BankQuery query,
  ) async {
    if (bankId <= 0) return const Left(ValidationFailure());
    return _read(remote.accounts(bankId, query));
  }

  @override
  Future<Either<Failure, Bank>> saveBank(BankDraft draft, {int? id}) async {
    if (!draft.isValid || id != null && id <= 0) {
      return const Left(ValidationFailure());
    }
    return _read(remote.saveBank(draft, id));
  }

  @override
  Future<Either<Failure, Bank>> setBankActive(Bank bank, bool active) =>
      _read(remote.setBankActive(bank, active));

  @override
  Future<Either<Failure, BankAccount>> saveAccount(
    BankAccountDraft draft, {
    BankAccount? original,
  }) async {
    if (!draft.isValid) return const Left(ValidationFailure());
    if (original != null &&
        (original.draft.bankId != draft.bankId ||
            original.draft.currencyId != draft.currencyId ||
            original.draft.branchId != draft.branchId)) {
      return const Left(ValidationFailure(
        messageKey: BanksFailureKeys.immutableSource,
      ));
    }
    return _read(remote.saveAccount(draft, original));
  }

  @override
  Future<Either<Failure, BankAccount>> setAccountActive(
    BankAccount account,
    bool active,
  ) => _read(remote.setAccountActive(account, active));

  @override
  Future<Either<Failure, PaginatedResult<BankReference>>> references(
    BankReferenceKind kind,
    String search,
    int page, {
    List<int>? branchIds,
  }) async {
    if (page < 1) return const Left(ValidationFailure());
    if (kind == BankReferenceKind.branch) {
      if (branchIds == null) return const Left(PermissionFailure());
      if (branchIds.isEmpty) {
        return Right(PaginatedResult(
          items: const [], totalCount: 0, currentPage: page, totalPages: 0,
        ));
      }
    }
    return _read(remote.references(
      kind,
      search,
      page,
      branchIds: kind == BankReferenceKind.branch ? branchIds : null,
    ));
  }
}

