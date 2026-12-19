import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'lookup_picker_state.dart';

class LookupPickerCubit extends Cubit<LookupPickerState> {
  LookupPickerCubit({
    required SearchCatalogLookupUseCase searchLookup,
    required GetCatalogLookupUseCase getLookup,
    required CatalogLookupKind kind,
    Set<int> selectedIds = const {},
    int? parentId,
    bool activeOnly = true,
  }) : _parentId = parentId,
       _searchLookup = searchLookup,
       _getLookup = getLookup,
       _kind = kind,
       _localItems = null,
       super(
         LookupPickerState(
           selectedIds: selectedIds,
           parentId: parentId,
           activeOnly: activeOnly,
         ),
       );

  /// Creates a picker backed by an already-loaded, bounded set of values.
  ///
  /// This is used when a feature owns the source and lifecycle of its lookup
  /// data (for example, product color references and size options).
  LookupPickerCubit.fromItems({
    required CatalogLookupKind kind,
    required List<CatalogLookup> items,
    Set<int> selectedIds = const {},
  }) : _parentId = null,
       _searchLookup = null,
       _getLookup = null,
       _kind = kind,
       _localItems = List<CatalogLookup>.unmodifiable(items),
       super(
         LookupPickerState(
           status: items.isEmpty
               ? LookupPickerStatus.empty
               : LookupPickerStatus.content,
           items: items,
           known: {for (final item in items) item.id: item},
           selectedIds: selectedIds,
         ),
       );

  final SearchCatalogLookupUseCase? _searchLookup;
  final GetCatalogLookupUseCase? _getLookup;
  List<CatalogLookup>? _localItems;
  final CatalogLookupKind _kind;
  int? _parentId;
  List<CatalogLookup> _allItems = const [];
  bool _hasLoadedAllItems = false;
  Timer? _debounce;
  int _requestVersion = 0;
  late ({int page, String search, bool append}) _lastFetch = (
    page: 1,
    search: state.query,
    append: false,
  );

  Future<void> load() {
    if (_localItems != null) return Future<void>.value();
    return _fetch(page: 1, search: state.query, append: false);
  }

  /// Replaces the bounded local snapshot without resetting selected IDs.
  void replaceLocalItems(List<CatalogLookup> items) {
    if (_localItems == null || isClosed) return;
    _localItems = List<CatalogLookup>.unmodifiable(items);
    final known = <int, CatalogLookup>{...state.known};
    for (final item in items) {
      known[item.id] = item;
    }
    emit(
      state.copyWith(
        status: items.isEmpty
            ? LookupPickerStatus.empty
            : LookupPickerStatus.content,
        items: items,
        known: known,
        page: 1,
        hasMore: false,
        clearFailure: true,
      ),
    );
  }

  /// Debounced entry point for text fields that do not debounce themselves.
  void search(String value) {
    _debounce?.cancel();
    _debounce = Timer(AppEntityPickerTokens.searchDebounce, () {
      applyQuery(search: value, replaceFilters: false);
    });
  }

  /// Use with Core SearchableDropdown, which already debounces query changes.
  Future<void> searchImmediately(String value) {
    _debounce?.cancel();
    return applyQuery(search: value, replaceFilters: false);
  }

  Future<void> applyQuery({
    required String search,
    bool? hasCode,
    LookupLevel? level,
    LookupSort? sort,
    bool replaceFilters = true,
  }) {
    _debounce?.cancel();
    _requestVersion++;
    emit(
      state.copyWith(
        query: search,
        page: 1,
        hasMore: false,
        hasCode: replaceFilters ? hasCode : state.hasCode,
        clearHasCode: replaceFilters && hasCode == null,
        level: replaceFilters ? (level ?? LookupLevel.any) : state.level,
        sort: replaceFilters ? sort : state.sort,
        clearSort: replaceFilters && sort == null,
        status: LookupPickerStatus.loading,
        clearFailure: true,
      ),
    );
    return _fetch(page: 1, search: search, append: false);
  }

  Future<void> setActiveOnly(bool activeOnly) {
    _debounce?.cancel();
    _requestVersion++;
    if (!_kind.isServerPaged) {
      _hasLoadedAllItems = false;
      _allItems = const [];
    }
    emit(
      state.copyWith(
        activeOnly: activeOnly,
        status: LookupPickerStatus.loading,
        clearFailure: true,
      ),
    );
    return _fetch(page: 1, search: state.query, append: false);
  }

  Future<void> setParentId(int? parentId) {
    _debounce?.cancel();
    _requestVersion++;
    _parentId = parentId;
    emit(
      state.copyWith(
        parentId: parentId,
        clearParent: parentId == null,
        status: LookupPickerStatus.loading,
        clearFailure: true,
      ),
    );
    return _fetch(page: 1, search: state.query, append: false);
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.status == LookupPickerStatus.loadingMore) {
      return;
    }
    await _fetch(page: state.page + 1, search: state.query, append: true);
  }

  Future<void> retry() => _fetch(
    page: _lastFetch.page,
    search: _lastFetch.search,
    append: _lastFetch.append,
  );

  void setSelected(Set<int> ids) => emit(state.copyWith(selectedIds: ids));

  CatalogLookup? resolve(int id) => state.known[id];

  Future<void> refresh() {
    _debounce?.cancel();
    _requestVersion++;
    // Local catalogs are cached as a complete list. Invalidate the fetched
    // snapshot but retain _allItems so insertCreated entries survive the merge
    // performed by _fetch after the remote reload.
    if (!_kind.isServerPaged) _hasLoadedAllItems = false;
    return _fetch(page: 1, search: state.query, append: false);
  }

  /// Resolves a newly created lookup even when server paging excludes it from
  /// the currently loaded page, then pins it in the local options.
  Future<CatalogLookup?> loadById(int id) async {
    if (isClosed) return null;
    final getLookup = _getLookup;
    if (getLookup == null) return null;
    final result = await getLookup.byId(_kind, id);
    if (isClosed) return null;
    return result.fold((_) => null, (found) {
      if (found == null || found.id != id) return null;
      insertCreated(found);
      return found;
    });
  }

  /// Keeps a newly created item available and selected across subsequent pages.
  void insertCreated(CatalogLookup item) {
    if (isClosed) return;
    if (!_kind.isServerPaged) {
      final cached = <int, CatalogLookup>{
        for (final existing in _allItems) existing.id: existing,
        item.id: item,
      };
      _allItems = cached.values.toList(growable: false);
    }
    final merged = <int, CatalogLookup>{
      for (final existing in state.items) existing.id: existing,
      item.id: item,
    };
    final known = <int, CatalogLookup>{...state.known, item.id: item};
    emit(
      state.copyWith(
        items: merged.values.toList(growable: false),
        known: known,
        selectedIds: {...state.selectedIds, item.id},
        status: LookupPickerStatus.content,
        clearFailure: true,
      ),
    );
  }

  Future<void> _fetch({
    required int page,
    required String search,
    required bool append,
  }) async {
    _lastFetch = (page: page, search: search, append: append);
    final version = ++_requestVersion;
    emit(
      state.copyWith(
        status: append
            ? LookupPickerStatus.loadingMore
            : LookupPickerStatus.loading,
        clearFailure: true,
      ),
    );
    if (_localItems != null) {
      final items = _localItems!;
      final known = <int, CatalogLookup>{...state.known};
      for (final item in items) {
        known[item.id] = item;
      }
      emit(
        state.copyWith(
          status: items.isEmpty
              ? LookupPickerStatus.empty
              : LookupPickerStatus.content,
          items: items,
          known: known,
          page: 1,
          hasMore: false,
          clearFailure: true,
        ),
      );
      return;
    }
    if (!_kind.isServerPaged) {
      if (!_hasLoadedAllItems) {
        final getLookup = _getLookup;
        if (getLookup == null) return;
        final lookupResult = await getLookup(
          _kind,
          activeOnly: state.activeOnly,
        );
        if (isClosed || version != _requestVersion) return;
        Failure? lookupFailure;
        lookupResult.fold((failure) => lookupFailure = failure, (items) {
          _allItems = List<CatalogLookup>.unmodifiable([
            ...items,
            for (final existing in _allItems)
              if (!items.any((item) => item.id == existing.id)) existing,
          ]);
          _hasLoadedAllItems = true;
        });
        if (lookupFailure != null) {
          emit(
            state.copyWith(
              status: LookupPickerStatus.error,
              failure: lookupFailure,
              clearFailure: false,
            ),
          );
          return;
        }
      }
      final known = <int, CatalogLookup>{...state.known};
      for (final item in _allItems) {
        known[item.id] = item;
      }
      final scopedItems = _kind == CatalogLookupKind.sizes
          ? (_parentId == null
                ? const <CatalogLookup>[]
                : _allItems
                      .where((item) => item.parentId == _parentId)
                      .toList(growable: false))
          : _allItems;
      emit(
        state.copyWith(
          status: scopedItems.isEmpty
              ? LookupPickerStatus.empty
              : LookupPickerStatus.content,
          items: scopedItems,
          known: known,
          page: 1,
          hasMore: false,
          clearFailure: true,
        ),
      );
      return;
    }

    final searchLookup = _searchLookup;
    if (searchLookup == null) return;
    final result = await searchLookup(
      _kind,
      LookupQuery(
        search: search,
        page: page,
        pageSize: 25,
        parentId: _parentId,
        activeOnly: state.activeOnly,
        sort: state.sort,
        hasCode: state.hasCode,
        level: state.level,
      ),
    );
    if (isClosed || version != _requestVersion) return;
    result.fold(
      (failure) => emit(
        state.copyWith(status: LookupPickerStatus.error, failure: failure),
      ),
      (LookupPage value) {
        final items = append ? [...state.items, ...value.items] : value.items;
        final known = <int, CatalogLookup>{...state.known};
        for (final item in items) {
          known[item.id] = item;
        }
        emit(
          state.copyWith(
            status: items.isEmpty
                ? (search.trim().isEmpty
                      ? LookupPickerStatus.empty
                      : LookupPickerStatus.noResults)
                : LookupPickerStatus.content,
            items: items,
            known: known,
            page: value.page,
            hasMore: value.hasMore,
            clearFailure: true,
          ),
        );
      },
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    _requestVersion++;
    return super.close();
  }
}
