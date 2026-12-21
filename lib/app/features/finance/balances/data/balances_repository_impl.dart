import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/balances/data/balance_queries.dart';
import 'package:accounting_software/app/features/finance/balances/data/balances_remote.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balances_repository.dart';

class BalancesRepositoryImpl implements BalancesRepository {
  const BalancesRepositoryImpl(this.remote);
  final BalancesRemote remote;

  Future<Either<Failure, T>> _read<T>(Future<ApiResult<T>> request) async =>
      (await request).toEither();

  @override
  Future<Either<Failure, PaginatedResult<BalanceRow>>> read(
    BalanceQuery query, BalanceScope scope,
  ) async {
    if (!scope.allowsBranch(query.branchId) ||
        (query.tab == BalanceTab.accounts && query.branchId == -1)) {
      return const Left(PermissionFailure());
    }
    if (query.page < 1 || query.pageSize < 1 || query.pageSize > 100 ||
        (query.currencyId != null && query.currencyId! <= 0)) {
      return const Left(ValidationFailure());
    }
    if (!BalanceQueries.branchProjection(query)) {
      final result = await _read(remote.read(query));
      return scope.allowsBranch(query.branchId) ? result : const Left(PermissionFailure());
    }
    // A branch filter is applied in the database, never to an unscoped aggregate.
    // The following intersection is role membership only, not authorization.
    // Keep source amounts untouched; count/paginate after membership.
    final selected = <BalanceRow>[];
    final seen = <Object>{};
    var eligible = 0, page = 1;
    final start = (query.page - 1) * query.pageSize;
    while (true) {
      if (!scope.allowsBranch(query.branchId)) return const Left(PermissionFailure());
      final result = await _read(remote.read(query.copyWith(page: page, pageSize: 100)));
      final rows = result.fold<PaginatedResult<BalanceRow>?>((_) => null, (r) => r);
      if (rows == null) return result.fold(Left.new, (_) => const Left(UnexpectedFailure()));
      if (rows.items.isNotEmpty) {
        final ids = rows.items.map((row) => row.id).toSet();
        final members = <int>{};
        var memberPage = 1;
        while (true) {
          if (!scope.allowsBranch(query.branchId)) return const Left(PermissionFailure());
          final response = await _read(remote.roleIds(query.tab, ids, memberPage));
          final roles = response.fold<PaginatedResult<int>?>((_) => null, (r) => r);
          if (roles == null) return response.fold(Left.new, (_) => const Left(UnexpectedFailure()));
          members.addAll(roles.items);
          if (!roles.hasNextPage && (roles.totalIsExact || roles.items.length < 100)) break;
          if (roles.items.isEmpty) return const Left(UnexpectedFailure());
          memberPage++;
        }
        for (final row in rows.items) {
          if (!members.contains(row.id) || !seen.add(row.identity)) continue;
          if (eligible >= start && selected.length < query.pageSize) selected.add(row);
          eligible++;
        }
      }
      if (!rows.hasNextPage && (rows.totalIsExact || rows.items.length < 100)) break;
      if (rows.items.isEmpty) return const Left(UnexpectedFailure());
      page++;
    }
    if (!scope.allowsBranch(query.branchId)) return const Left(PermissionFailure());
    return Right(PaginatedResult(items: selected, totalCount: eligible,
      currentPage: query.page, totalPages: eligible == 0 ? 1 : (eligible / query.pageSize).ceil()));
  }
}
