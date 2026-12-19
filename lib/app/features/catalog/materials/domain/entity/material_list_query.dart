import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum MaterialStatusFilter { all, active, inactive }

enum MaterialSortField {
  name('name'),
  code('code'),
  status('is_active');

  const MaterialSortField(this.column);
  final String column;

  static MaterialSortField? tryParse(String? key) {
    for (final value in values) {
      if (value.name == key) return value;
    }
    return null;
  }
}

class MaterialSort extends Equatable {
  const MaterialSort(this.field, this.ascending);
  final MaterialSortField field;
  final bool ascending;

  @override
  List<Object?> get props => [field, ascending];
}

class MaterialListQuery extends Equatable
    implements PagedQuery<MaterialListQuery> {
  const MaterialListQuery({
    this.search = '',
    this.status = MaterialStatusFilter.all,
    this.type,
    this.sortCriteria = const SortCriteria.single(MaterialSortField.name),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final MaterialStatusFilter status;
  final String? type;
  final SortCriteria<MaterialSortField> sortCriteria;
  MaterialSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  List<MaterialSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      MaterialSort(criterion.field, criterion.ascending),
  ];

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != MaterialStatusFilter.all || type != null;

  @override
  MaterialListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  MaterialListQuery withPage(int value) => copyWith(page: value);

  @override
  MaterialListQuery cleared() => copyWith(
    search: '',
    status: MaterialStatusFilter.all,
    type: null,
    clearType: true,
    page: 1,
  );

  MaterialListQuery withSorts(List<MaterialSort> values) {
    if (values.isEmpty || hasSameSorts(values)) return this;
    return copyWith(
      sortCriteria: SortCriteria.of([
        for (final value in values)
          SortCriterion(
            value.field,
            value.ascending
                ? SortDirection.ascending
                : SortDirection.descending,
          ),
      ]),
      page: 1,
    );
  }

  MaterialListQuery withSort(MaterialSortField field, bool ascending) =>
      withSorts([
        MaterialSort(field, ascending),
        for (final criterion in sorts)
          if (criterion.field != field) criterion,
      ]);

  bool hasSameSorts(List<MaterialSort> values) {
    if (values.isEmpty || values.length != sorts.length) return false;
    return values.asMap().entries.every(
      (entry) => entry.value == sorts[entry.key],
    );
  }

  MaterialListQuery copyWith({
    String? search,
    MaterialStatusFilter? status,
    String? type,
    bool clearType = false,
    SortCriteria<MaterialSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => MaterialListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    type: clearType ? null : type ?? this.type,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [
    search,
    status,
    type,
    sortCriteria,
    page,
    pageSize,
  ];
}
