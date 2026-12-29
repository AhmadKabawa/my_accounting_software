import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/inventory/data/inventory_repository.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';

class InventoryCubit
    extends PagedListCubit<StockRow, InventoryQuery, PagedMutationKind> {
  InventoryCubit(
    this.repository,
    this.access,
    this.options,
    FlashMessages messages, {
    int? variant,
  }) : super(
         initialQuery: InventoryQuery(
           history: variant != null,
           variant: variant,
         ),
         flashMessages: messages,
       );
  final InventoryRepository repository;
  final AccessCubit access;
  final StockLookups options;
  InventoryScope get scope =>
      InventoryScope(access.state.isReady ? access.state.snapshot : null);
  int? lowCount;
  int _historyRequest = 0;
  ({
    InventoryQuery query,
    InventoryScope scope,
    int? branch,
    String? summary,
    bool summaryUnavailable,
    bool costsUnavailable,
  })? _historyDetails;

  bool get _detailsCurrent {
    final details = _historyDetails;
    return details != null &&
        access.state.isReady &&
        details.query == state.query &&
        details.scope == scope &&
        details.branch == access.state.selectedBranchId;
  }
  String? get summary => _detailsCurrent ? _historyDetails?.summary : null;
  bool get summaryUnavailable => _detailsCurrent &&
      (_historyDetails?.summaryUnavailable ?? false);
  bool get costsUnavailable => scope.canSeeCosts && _detailsCurrent &&
      (_historyDetails?.costsUnavailable ?? false);
  @override
  Future<Either<Failure, PaginatedResult<StockRow>>> fetch(
    InventoryQuery query,
  ) async {
    final request = ++_historyRequest;
    final current = scope;
    final selectedBranch = access.state.selectedBranchId;
    bool allowed() =>
        !isClosed &&
        access.state.isReady &&
        access.state.selectedBranchId == selectedBranch &&
        scope == current;
    final result = await repository.read(query, current, options);
    if (!allowed()) return const Left(PermissionFailure());
    if (result.isLeft()) return result;
    if (query.history) {
      final record = await repository.summary(query.variant!, current);
      if (!allowed()) return const Left(PermissionFailure());
      if (request != _historyRequest || state.query != query) return result;
      var historyRows = result;
      var costsFailed = false;
      if (current.canSeeCosts) {
        final costs = await repository.costs(
          current,
          result.getOrElse(() => throw StateError('unreachable')).items,
          allowed,
        );
        if (!allowed()) return const Left(PermissionFailure());
        costsFailed = costs.isLeft();
        if (!costsFailed) {
          final values = costs.getOrElse(() => {});
          historyRows = result.map(
            (p) => p.copyWith(
              items: [
                for (final row in p.items)
                  {...row, 'display_cost': values[row['id']]},
              ],
            ),
          );
        }
      }
      // Details belong only to the same completed list read. A late
      // supplementary response must not overwrite the current query.
      if (request == _historyRequest && state.query == query) {
        _historyDetails = (
          query: query,
          scope: current,
          branch: selectedBranch,
          summary: record.fold<String?>((_) => null, (value) => value),
          summaryUnavailable: record.isLeft(),
          costsUnavailable: costsFailed,
        );
      }
      return historyRows;
    } else {
      final low = query.tab == StockTab.low
          ? result
          : await repository.read(
              query.change(tab: StockTab.low, pageSize: 1),
              current,
              options,
            );
      if (!allowed()) return const Left(PermissionFailure());
      lowCount = low.fold(
        (_) => null,
        (p) => p.totalIsExact ? p.totalCount : null,
      );
    }
    return result;
  }

  @override
  void applyQuery(InventoryQuery query) {
    if (query != state.query) {
      _historyRequest++;
      _historyDetails = null;
    }
    if (query.withPage(1) != state.query.withPage(1)) {
      lowCount = null;
      emit(state.copyWith(query: query, clearResult: true, clearFailure: true));
    } else {
      super.applyQuery(query);
    }
  }

  @override
  void searchChanged(String value) {
    if (value != state.query.search) {
      _historyRequest++;
      _historyDetails = null;
    }
    super.searchChanged(value);
  }

  Future<void> setQuery(InventoryQuery query) => applyQueryAndLoad(query);

  Future<void> setSort(String? key, bool ascending) => setQuery(
    state.query.change(
      sort: StockSort.values.where((value) => value.name == key).firstOrNull,
      clearSort: key == null,
      ascending: ascending,
    ),
  );

  Future<List<int?>> counts(InventoryQuery query) async {
    final current = scope;
    final selectedBranch = access.state.selectedBranchId;
    final seed = query.change(pageSize: 1, clearSort: true);
    final totals = await Future.wait([
      for (final filter
          in query.history
              ? StockDirection.values
              : [StockTab.low, StockTab.transit])
        repository
            .read(
              switch (filter) {
                final StockDirection direction => seed.change(
                  direction: direction,
                ),
                final StockTab tab => seed.change(tab: tab),
                _ => seed,
              },
              current,
              options,
            )
            .then(
              (result) => result.fold(
                (_) => null,
                (page) => page.totalIsExact ? page.totalCount : null,
              ),
            ),
    ]);
    return !isClosed &&
            access.state.isReady &&
            access.state.selectedBranchId == selectedBranch &&
            scope == current
        ? totals
        : List<int?>.filled(2, null);
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(StockRow item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
