import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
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
    GetCatalogLookupUseCase? getLookup,
    required CatalogLookupKind kind,
    Set<int> selectedIds = const {},
    int? parentId,
    bool activeOnly = true,
    this.quickCreateContract,
  }) : _parentId = parentId,
       _searchLookup = searchLookup,
       _getLookup = getLookup,
       _kind = kind,
       super(
         LookupPickerState(
           selectedIds: selectedIds,
           parentId: parentId,
           activeOnly: activeOnly,
         ),
       );

  final SearchCatalogLookupUseCase _searchLookup;
  final GetCatalogLookupUseCase? _getLookup;
  final CatalogLookupKind _kind;
  final QuickCreateContract? quickCreateContract;
  int? _parentId;
  List<CatalogLookup> _allItems = const [];
  bool _hasLoadedAllItems = false;
  Timer? _debounce;
  int _requestVersion = 0;

  Future<void> load() => _fetch(page: 1, search: state.query, append: false);

  /// Debounced entry point for text fields that do not debounce themselves.
  void search(String value) {
    _requestVersion++;
    _debounce?.cancel();
    emit(
      state.copyWith(
        query: value,
        status: LookupPickerStatus.loading,
        clearFailure: true,
      ),
    );
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _fetch(page: 1, search: value, append: false);
    });
  }

  /// Use with Core SearchableDropdown, which already debounces query changes.
  Future<void> searchImmediately(String value) {
    _debounce?.cancel();
    emit(
      state.copyWith(
        query: value,
        status: LookupPickerStatus.loading,
        clearFailure: true,
      ),
    );
    return _fetch(page: 1, search: value, append: false);
  }

  Future<void> setActiveOnly(bool activeOnly) {
    _debounce?.cancel();
    _requestVersion++;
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
    page: state.items.isEmpty ? 1 : state.page,
    search: state.query,
    append: state.items.isNotEmpty,
  );

  void setSelected(Set<int> ids) => emit(state.copyWith(selectedIds: ids));

  Future<void> refresh() {
    _debounce?.cancel();
    _requestVersion++;
    return _fetch(page: 1, search: state.query, append: false);
  }

  /// Resolves a newly created lookup even when server paging excludes it from
  /// the currently loaded page, then pins it in the local options.
  Future<CatalogLookup?> loadById(int id) async {
    final getLookup = _getLookup;
    if (getLookup == null || isClosed) return null;
    final result = await getLookup(_kind);
    if (isClosed) return null;
    return result.fold((_) => null, (items) {
      CatalogLookup? found;
      for (final item in items) {
        if (item.id == id) {
          found = item;
          break;
        }
      }
      if (found == null) return null;
      final merged = <int, CatalogLookup>{
        for (final item in state.items) item.id: item,
        found.id: found,
      };
      emit(
        state.copyWith(
          items: merged.values.toList(growable: false),
          selectedIds: {...state.selectedIds, id},
          status: LookupPickerStatus.content,
          clearFailure: true,
        ),
      );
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
    emit(
      state.copyWith(
        items: merged.values.toList(growable: false),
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
    final version = ++_requestVersion;
    emit(
      state.copyWith(
        status: append
            ? LookupPickerStatus.loadingMore
            : LookupPickerStatus.loading,
        clearFailure: true,
      ),
    );
    if (!_kind.isServerPaged && _getLookup != null) {
      if (!_hasLoadedAllItems) {
        final lookupResult = await _getLookup(_kind);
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
      final term = search.trim().toLowerCase();
      final matches = term.isEmpty
          ? _allItems
          : _allItems
                .where(
                  (item) =>
                      item.name.toLowerCase().contains(term) ||
                      (item.code?.toLowerCase().contains(term) ?? false),
                )
                .toList(growable: false);
      emit(
        state.copyWith(
          status: matches.isEmpty
              ? (term.isEmpty
                    ? LookupPickerStatus.empty
                    : LookupPickerStatus.noResults)
              : LookupPickerStatus.content,
          items: matches,
          page: 1,
          hasMore: false,
          clearFailure: true,
        ),
      );
      return;
    }

    final result = await _searchLookup(
      _kind,
      LookupQuery(
        search: search,
        page: page,
        pageSize: 25,
        parentId: _parentId,
        activeOnly: state.activeOnly,
      ),
    );
    if (isClosed || version != _requestVersion) return;
    result.fold(
      (failure) => emit(
        state.copyWith(status: LookupPickerStatus.error, failure: failure),
      ),
      (LookupPage value) {
        final items = append ? [...state.items, ...value.items] : value.items;
        emit(
          state.copyWith(
            status: items.isEmpty
                ? (search.trim().isEmpty
                      ? LookupPickerStatus.empty
                      : LookupPickerStatus.noResults)
                : LookupPickerStatus.content,
            items: items,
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
