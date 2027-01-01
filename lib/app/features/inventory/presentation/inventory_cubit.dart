import '../adjustments/domain/count_catalog.dart';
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

typedef _BalanceCountKey = ({
  InventoryScope scope,
  int? branch,
  String search,
  int? warehouse,
  int? product,
  int? variant,
  bool damaged,
});

typedef _BalanceCountSnapshot = ({
  _BalanceCountKey key,
  Future<int?> low,
  Future<int?> transit,
});

class InventoryCubit
    extends PagedListCubit<StockRow, InventoryQuery, PagedMutationKind> {
  InventoryCubit(
    this.repository,
    this.access,
    this.options,
    FlashMessages messages, {
    int? variant,
    int? warehouse,
    int? product,
  }) : super(
         initialQuery: InventoryQuery(
           warehouse: warehouse,
           product: product,
           history: variant != null,
           variant: variant,
         ),
         flashMessages: messages,
       );
  final InventoryRepository repository;
  final AccessCubit access;
  final StockLookups options;
  late final picker = CountCatalog({}, {}, {}, {}, search: repository.picker);
  InventoryScope get scope =>
      InventoryScope(access.state.isReady ? access.state.snapshot : null);
  _BalanceCountSnapshot? _balanceCountSnapshot;
  int? _lowCount;
  int _balanceCountRevision = 0;
  int get balanceCountRevision => _balanceCountRevision;
  int? get lowCount =>
      access.state.isReady &&
          _balanceCountSnapshot?.key ==
              _balanceCountKey(state.query, scope, access.state.selectedBranchId)
      ? _lowCount
      : null;

  _BalanceCountKey _balanceCountKey(
    InventoryQuery query,
    InventoryScope current,
    int? branch,
  ) => (
    scope: current,
    branch: branch,
    search: query.search,
    warehouse: query.warehouse,
    product: query.product,
    variant: query.variant,
    damaged: query.damaged,
  );

  void _invalidateBalanceCounts() {
    _balanceCountSnapshot = null;
    _lowCount = null;
    _balanceCountRevision++;
  }

  Future<int?> _exactCount(
    Future<Either<Failure, PaginatedResult<StockRow>>> page,
  ) async => (await page).fold(
    (_) => null,
    (result) => result.totalIsExact ? result.totalCount : null,
  );

  _BalanceCountSnapshot _balanceCounts(
    InventoryQuery query,
    InventoryScope current,
    int? branch, {
    Future<Either<Failure, PaginatedResult<StockRow>>>? selectedPage,
  }) {
    final key = _balanceCountKey(query, current, branch);
    final existing = _balanceCountSnapshot;
    if (existing != null && existing.key == key) return existing;
    final seed = query.change(pageSize: 1, clearSort: true);
    Future<int?> count(StockTab tab) => _exactCount(
      selectedPage != null && query.tab == tab
          ? selectedPage
          : repository.read(seed.change(tab: tab), current, options),
    );
    _lowCount = null;
    return _balanceCountSnapshot = (
      key: key,
      low: count(StockTab.low),
      transit: count(StockTab.transit),
    );
  }

  bool _countsCurrent(_BalanceCountSnapshot snapshot) =>
      !isClosed &&
      access.state.isReady &&
      _balanceCountSnapshot == snapshot &&
      snapshot.key == _balanceCountKey(
        state.query,
        scope,
        access.state.selectedBranchId,
      );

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
    final page = repository.read(query, current, options);
    final balanceCounts = query.history || !current.canRead || !access.state.isReady
        ? null
        : _balanceCounts(query, current, selectedBranch, selectedPage: page);
    final result = await page;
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
    } else if (balanceCounts != null) {
      final low = await balanceCounts.low;
      if (!allowed()) return const Left(PermissionFailure());
      if (_countsCurrent(balanceCounts)) _lowCount = low;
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
      if (!query.history &&
          _balanceCountKey(query, scope, access.state.selectedBranchId) !=
              _balanceCountKey(state.query, scope, access.state.selectedBranchId)) {
        _invalidateBalanceCounts();
      }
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
      if (!state.query.history) _invalidateBalanceCounts();
    }
    super.searchChanged(value);
  }

  @override
  Future<void> refresh() {
    if (!state.query.history) _invalidateBalanceCounts();
    return super.refresh();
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
    if (!query.history) {
      if (!access.state.isReady ||
          !current.canRead ||
          _balanceCountKey(query, current, selectedBranch) !=
              _balanceCountKey(state.query, current, selectedBranch)) {
        return List<int?>.filled(2, null);
      }
      final snapshot = _balanceCounts(query, current, selectedBranch);
      final totals = await Future.wait([snapshot.low, snapshot.transit]);
      return _countsCurrent(snapshot) ? totals : List<int?>.filled(2, null);
    }
    final seed = query.change(pageSize: 1, clearSort: true);
    final totals = await Future.wait([
      for (final direction in StockDirection.values)
        repository
            .read(
              seed.change(direction: direction),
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
