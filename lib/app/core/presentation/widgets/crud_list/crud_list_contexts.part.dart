part of 'crud_list_config.dart';

/// Stable presentation projection for loading, failed and stale-data states.
class CrudListStateView<T, Q extends PagedQuery<Q>> {
  CrudListStateView.from(PagedListState<T, Q> state)
    : rows = state.result?.items ?? <T>[],
      total = state.result?.totalCount ?? 0,
      loading = state.isInitialLoading,
      refreshing = state.isRefreshing,
      failure = state.hasData ? null : state.failure,
      refreshFailure = state.hasData ? state.failure : null;

  final List<T> rows;
  final int total;
  final bool loading;
  final bool refreshing;
  final Failure? failure;
  final Failure? refreshFailure;
}

/// The typed, feature-owned inputs needed to render a CRUD list.
class CrudSlotContext<T, Q extends PagedQuery<Q>, C> {
  const CrudSlotContext({
    required this.context,
    required this.state,
    required this.cubit,
    required this.canManage,
  });

  final BuildContext context;
  final PagedListState<T, Q> state;
  final C cubit;
  final bool canManage;
}

/// Adapts feature query sorting to the common filter and table controls.
class CrudSortConfig<Q, C> {
  const CrudSortConfig({
    this.options = const [],
    this.optionsForQuery,
    this.optionsForState,
    this.maxSorts = 0,
    required this.current,
    required this.tableKey,
    required this.tableAscending,
    required this.apply,
    required this.applyTable,
  });

  final List<FilterBarSortOption> options;
  final List<FilterBarSortOption> Function(Q query)? optionsForQuery;
  final List<FilterBarSortOption> Function(Q query, C cubit)? optionsForState;
  final int maxSorts;

  List<FilterBarSortOption> optionsFor(Q query, C cubit) =>
      optionsForState?.call(query, cubit) ??
      optionsForQuery?.call(query) ??
      options;
  final List<FilterBarSort> Function(Q query) current;
  final String? Function(Q query) tableKey;
  final bool Function(Q query) tableAscending;
  final void Function(C cubit, List<FilterBarSort> sorts) apply;
  final void Function(C cubit, DataTableSort sort) applyTable;
}

/// Values supplied to a feature's table/cards/grid builder.
class CrudDataContext<T, Q extends PagedQuery<Q>, C> {
  const CrudDataContext({
    this.context,
    required this.mode,
    required this.rows,
    required this.total,
    required this.query,
    required this.sortKey,
    required this.sortAscending,
    required this.onSort,
    required this.permission,
    required this.loading,
    required this.refreshing,
    required this.failure,
    required this.busyIds,
    required this.selectedIds,
    required this.onSelectionChanged,
    required this.onRetry,
    required this.onPageChanged,
    required this.addAction,
    required this.cubit,
    required this.rowId,
    required this.itemLabel,
    this.flows,
    this.canDuplicate = true,
    this.showAddAction = true,
    this.showRowActions = true,
    this.onPageSizeChanged,
  });

  final BuildContext? context;
  final AppViewMode? mode;
  final List<T> rows;
  final int total;
  final Q query;
  final String? sortKey;
  final bool sortAscending;
  final ValueChanged<DataTableSort> onSort;
  final Permission permission;
  final bool loading;
  final bool refreshing;
  final Failure? failure;
  final Set<Object> busyIds;
  final Set<Object> selectedIds;
  final ValueChanged<Set<Object>>? onSelectionChanged;
  final VoidCallback onRetry;
  final ValueChanged<int> onPageChanged;
  final ListAddAction addAction;
  final C cubit;
  final Object Function(T row) rowId;
  final String Function(T row) itemLabel;
  final CrudFlowsConfig<T, C>? flows;
  final bool canDuplicate;
  final bool showAddAction;
  final bool showRowActions;
  final ValueChanged<int>? onPageSizeChanged;
}

