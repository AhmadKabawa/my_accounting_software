import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';

enum BasicLookupStatus { initial, loading, content, error }

class BasicLookupState {
  const BasicLookupState({
    this.status = BasicLookupStatus.initial,
    this.items = const [],
    this.failure,
    this.query = '',
    this.page = 1,
    this.hasMore = false,
  });

  final BasicLookupStatus status;
  final List<CatalogLookup> items;
  final Failure? failure;
  final String query;
  final int page;
  final bool hasMore;
}

class BasicLookupParams {
  const BasicLookupParams(this.kind);
  final CatalogLookupKind kind;
}

class BasicLookupCubit extends Cubit<BasicLookupState> {
  BasicLookupCubit({
    required this.kind,
    required GetCatalogLookupUseCase getLookup,
    required SearchCatalogLookupUseCase searchLookup,
    this.quickCreateContract,
  }) : _getLookup = getLookup,
       _searchLookup = searchLookup,
       super(const BasicLookupState());

  final CatalogLookupKind kind;
  final GetCatalogLookupUseCase _getLookup;
  final SearchCatalogLookupUseCase _searchLookup;
  final QuickCreateContract? quickCreateContract;
  List<CatalogLookup> _allItems = const [];
  bool _hasLoadedAllItems = false;
  int _request = 0;

  Future<void> load() => searchImmediately(state.query);

  Future<void> refresh() => searchImmediately(state.query);

  Future<void> searchImmediately(String query) => search(query);

  Future<void> loadMore() async {
    if (!kind.isServerPaged ||
        !state.hasMore ||
        state.status == BasicLookupStatus.loading) {
      return;
    }
    final request = ++_request;
    final current = state;
    emit(
      BasicLookupState(
        status: BasicLookupStatus.loading,
        items: current.items,
        query: current.query,
        page: current.page,
        hasMore: current.hasMore,
      ),
    );
    final result = await _searchLookup(
      kind,
      LookupQuery(
        search: current.query,
        page: current.page + 1,
        pageSize: 25,
      ),
    );
    if (isClosed || request != _request) return;
    result.fold(
      (failure) => emit(
        BasicLookupState(
          status: BasicLookupStatus.error,
          items: current.items,
          failure: failure,
          query: current.query,
          page: current.page,
          hasMore: current.hasMore,
        ),
      ),
      (LookupPage value) => emit(
        BasicLookupState(
          status: BasicLookupStatus.content,
          items: [...current.items, ...value.items],
          query: current.query,
          page: value.page,
          hasMore: value.hasMore,
        ),
      ),
    );
  }

  /// Adds a just-created lookup to the visible state without another request.
  /// The complete local cache is updated only for non-paginated lookups.
  void insertCreated(CatalogLookup item) {
    if (isClosed) return;
    if (!kind.isServerPaged) {
      _allItems = _withItem(_allItems, item);
    }
    final current = state;
    emit(
      BasicLookupState(
        status: current.status,
        items: _withItem(current.items, item),
        failure: current.failure,
        query: current.query,
        page: current.page,
        hasMore: current.hasMore,
      ),
    );
  }

  List<CatalogLookup> _withItem(List<CatalogLookup> items, CatalogLookup item) {
    final index = items.indexWhere((existing) => existing.id == item.id);
    if (index == -1) return [...items, item];
    final updated = List<CatalogLookup>.of(items);
    updated[index] = item;
    return updated;
  }

  Future<void> search(String query) async {
    final request = ++_request;
    final previous = state;
    emit(
      BasicLookupState(
        status: BasicLookupStatus.loading,
        items: previous.items,
        query: query,
        page: 1,
        hasMore: false,
      ),
    );
    if (kind.isServerPaged) {
      final result = await _searchLookup(
        kind,
        LookupQuery(search: query, page: 1, pageSize: 25),
      );
      if (isClosed || request != _request) return;
      result.fold(
        (failure) => emit(
          BasicLookupState(
            status: BasicLookupStatus.error,
            items: previous.items,
            failure: failure,
            query: query,
          ),
        ),
        (LookupPage value) => emit(
          BasicLookupState(
            status: BasicLookupStatus.content,
            items: value.items,
            query: query,
            page: value.page,
            hasMore: value.hasMore,
          ),
        ),
      );
      return;
    }

    if (!_hasLoadedAllItems) {
      final result = await _getLookup(kind);
      if (isClosed || request != _request) return;
      final failure = result.fold<Failure?>((value) => value, (_) => null);
      if (failure != null) {
        emit(
          BasicLookupState(
            status: BasicLookupStatus.error,
            items: previous.items,
            failure: failure,
            query: query,
          ),
        );
        return;
      }
      final fetched = result.getOrElse(() => const <CatalogLookup>[]);
      _allItems = [
        ...fetched,
        for (final item in _allItems)
          if (!fetched.any((loaded) => loaded.id == item.id)) item,
      ];
      _hasLoadedAllItems = true;
    }
    final term = query.trim().toLowerCase();
    emit(
      BasicLookupState(
        status: BasicLookupStatus.content,
        query: query,
        items: term.isEmpty
            ? _allItems
            : _allItems
                  .where(
                    (item) =>
                        item.name.toLowerCase().contains(term) ||
                        (item.code?.toLowerCase().contains(term) ?? false),
                  )
                  .toList(),
      ),
    );
  }
}
