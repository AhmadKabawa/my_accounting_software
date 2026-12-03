import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';

enum BasicLookupStatus { initial, loading, content, error }

class BasicLookupState {
  const BasicLookupState({
    this.status = BasicLookupStatus.initial,
    this.items = const [],
    this.failure,
  });

  final BasicLookupStatus status;
  final List<CatalogLookup> items;
  final Failure? failure;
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
  }) : _getLookup = getLookup,
       _searchLookup = searchLookup,
       super(const BasicLookupState());

  final CatalogLookupKind kind;
  final GetCatalogLookupUseCase _getLookup;
  final SearchCatalogLookupUseCase _searchLookup;
  List<CatalogLookup> _allItems = const [];
  int _request = 0;

  Future<void> load() => search('');

  Future<void> search(String query) async {
    final request = ++_request;
    emit(
      BasicLookupState(status: BasicLookupStatus.loading, items: state.items),
    );
    if (kind.isServerPaged) {
      final result = await _searchLookup(
        kind,
        LookupQuery(search: query, page: 1, pageSize: 100),
      );
      if (isClosed || request != _request) return;
      result.fold(
        (failure) => emit(
          BasicLookupState(
            status: BasicLookupStatus.error,
            items: state.items,
            failure: failure,
          ),
        ),
        (page) => emit(
          BasicLookupState(
            status: BasicLookupStatus.content,
            items: page.items,
          ),
        ),
      );
      return;
    }

    if (_allItems.isEmpty) {
      final result = await _getLookup(kind);
      if (isClosed || request != _request) return;
      final failure = result.fold<Failure?>((value) => value, (_) => null);
      if (failure != null) {
        emit(
          BasicLookupState(
            status: BasicLookupStatus.error,
            items: state.items,
            failure: failure,
          ),
        );
        return;
      }
      _allItems = result.getOrElse(() => const []);
    }
    final term = query.trim().toLowerCase();
    emit(
      BasicLookupState(
        status: BasicLookupStatus.content,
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
