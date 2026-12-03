import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

enum LookupPickerStatus { initial, loading, content, empty, noResults, error, loadingMore }

class LookupPickerState extends Equatable {
  LookupPickerState({
    this.status = LookupPickerStatus.initial,
    List<CatalogLookup> items = const [],
    Set<int> selectedIds = const {},
    this.query = '',
    this.page = 1,
    this.hasMore = false,
    this.failure,
  }) : items = List.unmodifiable(items), selectedIds = Set.unmodifiable(selectedIds);

  final LookupPickerStatus status;
  final List<CatalogLookup> items;
  final Set<int> selectedIds;
  final String query;
  final int page;
  final bool hasMore;
  final Failure? failure;

  LookupPickerState copyWith({
    LookupPickerStatus? status,
    List<CatalogLookup>? items,
    Set<int>? selectedIds,
    String? query,
    int? page,
    bool? hasMore,
    Failure? failure,
    bool clearFailure = false,
  }) => LookupPickerState(
    status: status ?? this.status,
    items: items ?? this.items,
    selectedIds: selectedIds ?? this.selectedIds,
    query: query ?? this.query,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, items, selectedIds, query, page, hasMore, failure];
}
