import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balances_repository.dart';

class BalancesCubit
    extends PagedListCubit<BalanceRow, BalanceQuery, PagedMutationKind> {
  BalancesCubit(this.repository, this.access, FlashMessages messages)
    : super(initialQuery: const BalanceQuery(), flashMessages: messages);
  final BalancesRepository repository;
  final AccessCubit access;
  BalanceScope get scope {
    final snapshot = access.state.isReady ? access.state.snapshot : null;
    return BalanceScope(
      snapshot,
      isCurrent: () =>
          !isClosed &&
          access.state.isReady &&
          access.state.snapshot == snapshot,
    );
  }

  @override
  Future<Either<Failure, PaginatedResult<BalanceRow>>> fetch(
    BalanceQuery query,
  ) async {
    final current = scope;
    if (!current.allowsBranch(query.branchId))
      return const Left(PermissionFailure());
    final result = await repository.read(query, current);
    if (!current.allowsBranch(query.branchId))
      return const Left(PermissionFailure());
    return result;
  }

  @override
  void applyQuery(BalanceQuery query) {
    final old = state.query;
    if (query.tab != old.tab ||
        query.branchId != old.branchId ||
        query.currencyId != old.currencyId) {
      selection.clear();
      // Do not display stale rows under a different tab or scope, even on failure.
      emit(state.copyWith(query: query, clearResult: true, clearFailure: true));
    } else {
      super.applyQuery(query);
    }
  }

  Future<void> setQuery(BalanceQuery query) => applyQueryAndLoad(query);
  Future<void> setTab(BalanceTab tab) => setQuery(
    state.query.copyWith(
      tab: tab,
      page: 1,
      clearBranch: tab == BalanceTab.accounts && state.query.branchId == -1,
    ),
  );

  Future<List<int?>> countRows(BalanceQuery query) => Future.wait([
    for (final tab in BalanceTab.values)
      if (tab != BalanceTab.accounts && query.branchId != null)
        // The current branch view has no role column. Its client intersection
        // supports paging, but cannot provide a server-issued summary count.
        Future<int?>.value()
      else
        fetch(query.copyWith(tab: tab, page: 1, pageSize: 1)).then(
          (result) => result.fold(
            (_) => null,
            (page) => page.totalIsExact ? page.totalCount : null,
          ),
        ),
  ]);

  @override
  Future<Either<Failure, Unit>> deleteItem(BalanceRow item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
