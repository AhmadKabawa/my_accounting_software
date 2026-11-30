import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum ColorStatusFilter { all, active, inactive }

enum ColorSortField {
  order('sort_order'),
  name('name'),
  newest('created_at'),
  code('code'),
  hue('hue');

  const ColorSortField(this.column);
  final String column;

  static ColorSortField? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name || value.column == name) return value;
    }
    return null;
  }
}

class ColorSort extends Equatable {
  const ColorSort(this.field, this.ascending);
  final ColorSortField field;
  final bool ascending;

  @override
  List<Object?> get props => [field, ascending];
}

class ColorListQuery extends Equatable implements PagedQuery<ColorListQuery> {
  const ColorListQuery({
    this.search = '',
    this.status = ColorStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(ColorSortField.order),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final ColorStatusFilter status;
  final SortCriteria<ColorSortField> sortCriteria;
  ColorSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  List<ColorSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      ColorSort(criterion.field, criterion.ascending),
  ];

  bool get isFiltered => hasActiveFilters;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != ColorStatusFilter.all;

  @override
  ColorListQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  ColorListQuery withPage(int value) => copyWith(page: value);

  @override
  ColorListQuery cleared() =>
      copyWith(search: '', status: ColorStatusFilter.all, page: 1);

  ColorListQuery withStatus(ColorStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);

  ColorListQuery withSorts(List<ColorSort> values) {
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

  ColorListQuery withSort(ColorSortField field, bool ascending) => withSorts([
    ColorSort(field, ascending),
    for (final criterion in sorts)
      if (criterion.field != field) criterion,
  ]);

  bool hasSameSorts(List<ColorSort> values) {
    if (values.isEmpty) return false;
    return values.length == sorts.length &&
        values.asMap().entries.every(
          (entry) => entry.value == sorts[entry.key],
        );
  }

  ColorListQuery copyWith({
    String? search,
    ColorStatusFilter? status,
    SortCriteria<ColorSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => ColorListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
