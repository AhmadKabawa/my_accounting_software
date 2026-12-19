import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_accounts_remote.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_failure_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart';

class FinancialAccountsRepositoryImpl implements FinancialAccountsRepository {
  const FinancialAccountsRepositoryImpl(this.remote);
  final FinancialAccountsRemote remote;

  Future<Either<Failure, T>> _read<T>(
    Future<ApiResult<T>> request,
  ) async => (await request).when(
    success: (value) => Right<Failure, T>(value),
    failure: (error) => Left<Failure, T>(
      error is ApiException && error.errorCode == '23505'
          ? const ValidationFailure(
              messageKey: FinancialAccountsFailureKeys.duplicate,
            )
          : ExceptionMapper.map(error),
    ),
  );

  @override
  Future<Either<Failure, PaginatedResult<FinancialAccount>>> accounts(
    FinancialAccountQuery query,
  ) => _read(remote.accounts(query));

  @override
  Future<Either<Failure, List<FinancialAccountBalance>>> balances(
    List<int> accountIds,
  ) async {
    if (accountIds.isEmpty) return const Right([]);
    final result = <FinancialAccountBalance>[];
    var page = 1;
    while (true) {
      final response = await _read(remote.balances(accountIds, page));
      final failure = response.fold((error) => error, (_) => null);
      if (failure != null) return Left(failure);
      final rows = response.getOrElse(
        () => throw StateError('Missing financial balance page'),
      );
      result.addAll(rows.items);
      if (!rows.hasNextPage) return Right(List.unmodifiable(result));
      if (rows.items.isEmpty) return const Left(UnexpectedFailure());
      page++;
    }
  }

  @override
  Future<Either<Failure, PaginatedResult<FinancialSource>>> sources(
    FinancialAccountType type, String search, int page, List<int> branchIds,
  ) async {
    if (type == FinancialAccountType.cash && branchIds.isEmpty) {
      return Right(PaginatedResult(
        items: const [], totalCount: 0, currentPage: page, totalPages: 0,
      ));
    }
    return _read(remote.sources(type, search, page, branchIds));
  }

  @override
  Future<Either<Failure, PaginatedResult<FinancialReference>>> glAccounts(
    String search, int page,
  ) => _read(remote.glAccounts(search, page));

  @override
  Future<Either<Failure, FinancialAccount>> save(
    FinancialAccountDraft draft, {
    FinancialAccount? original,
  }) async {
    if (!draft.isValid) return const Left(ValidationFailure());
    if (original != null && !original.draft.source.sameSource(draft.source)) {
      return const Left(ValidationFailure(
        messageKey: FinancialAccountsFailureKeys.changedSource,
      ));
    }
    var request = draft;
    if (original == null) {
      final source = await _read(remote.sources(
        draft.source.type, '', 1, null, id: draft.source.id,
      ));
      final error = source.fold((failure) => failure, (_) => null);
      if (error != null) return Left(error);
      final rows = source.getOrElse(
        () => throw StateError('Missing financial source page'),
      );
      if (rows.items.length != 1 ||
          !rows.items.single.sameSource(draft.source)) {
        return const Left(ValidationFailure(
          messageKey: FinancialAccountsFailureKeys.changedSource,
        ));
      }
      request = FinancialAccountDraft(
        name: draft.name,
        source: rows.items.single,
        glAccountId: draft.glAccountId,
      );
    }
    final glId = draft.glAccountId;
    if (glId != null && glId != original?.draft.glAccountId) {
      final gl = await _read(remote.glAccounts('', 1, id: glId));
      final error = gl.fold((failure) => failure, (_) => null);
      if (error != null) return Left(error);
      if (gl.fold((_) => false, (rows) => rows.items.length == 1) == false) {
        return const Left(ValidationFailure(
          messageKey: FinancialAccountsFailureKeys.invalidGl,
        ));
      }
    }
    return _read(remote.save(request, original));
  }

  @override
  Future<Either<Failure, FinancialAccount>> setActive(
    FinancialAccount account, bool active,
  ) => _read(remote.setActive(account, active));
}

