import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';

enum LookupPickerStatus {
  initial,
  loading,
  content,
  empty,
  noResults,
  error,
  loadingMore,
}

class LookupPickerState extends Equatable {
  LookupPickerState({
    this.status = LookupPickerStatus.initial,
    List<CatalogLookup> items = const [],
    Set<int> selectedIds = const {},
    Map<int, CatalogLookup> known = const {},
    this.query = '',
    this.page = 1,
    this.hasMore = false,
    this.activeOnly = true,
    this.parentId,
    this.hasCode,
    this.level = LookupLevel.any,
    this.sort,
    this.failure,
  }) : items = List.unmodifiable(items),
       selectedIds = Set.unmodifiable(selectedIds),
       known = Map.unmodifiable(known);

  final LookupPickerStatus status;
  final List<CatalogLookup> items;
  final Set<int> selectedIds;
  final Map<int, CatalogLookup> known;
  final String query;
  final int page;
  final bool hasMore;
  final bool activeOnly;
  final int? parentId;
  final bool? hasCode;
  final LookupLevel level;
  final LookupSort? sort;
  final Failure? failure;

  LookupPickerState copyWith({
    LookupPickerStatus? status,
    List<CatalogLookup>? items,
    Set<int>? selectedIds,
    Map<int, CatalogLookup>? known,
    String? query,
    int? page,
    bool? hasMore,
    bool? activeOnly,
    int? parentId,
    bool? hasCode,
    bool clearHasCode = false,
    LookupLevel? level,
    LookupSort? sort,
    bool clearSort = false,
    bool clearParent = false,
    Failure? failure,
    bool clearFailure = false,
  }) => LookupPickerState(
    status: status ?? this.status,
    items: items ?? this.items,
    selectedIds: selectedIds ?? this.selectedIds,
    known: known ?? this.known,
    query: query ?? this.query,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    activeOnly: activeOnly ?? this.activeOnly,
    parentId: clearParent ? null : parentId ?? this.parentId,
    hasCode: clearHasCode ? null : hasCode ?? this.hasCode,
    level: level ?? this.level,
    sort: clearSort ? null : sort ?? this.sort,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    selectedIds,
    known,
    query,
    page,
    hasMore,
    activeOnly,
    parentId,
    hasCode,
    level,
    sort,
    failure,
  ];
}
