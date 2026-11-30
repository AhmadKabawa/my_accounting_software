import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum ProductTypeStatusFilter { all, active, inactive }

enum ProductTypeSortField {
  name,
  sortOrder,
  usage;

  static ProductTypeSortField? tryParse(String? value) {
    for (final field in values) {
      if (field.name == value) return field;
    }
    return null;
  }
}

class ProductTypeListQuery extends Equatable
    implements PagedQuery<ProductTypeListQuery> {
  const ProductTypeListQuery({
    this.search = '',
    this.status = ProductTypeStatusFilter.all,
    this.sortCriteria = const SortCriteria<ProductTypeSortField>.single(
      ProductTypeSortField.sortOrder,
    ),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final ProductTypeStatusFilter status;
  final SortCriteria<ProductTypeSortField> sortCriteria;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty || status != ProductTypeStatusFilter.all;

  @override
  ProductTypeListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  ProductTypeListQuery withPage(int value) => copyWith(page: value);

  @override
  ProductTypeListQuery cleared() =>
      copyWith(search: '', status: ProductTypeStatusFilter.all, page: 1);

  ProductTypeListQuery withStatus(ProductTypeStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);

  ProductTypeListQuery withSort({
    required ProductTypeSortField field,
    required bool ascending,
  }) => copyWith(
    sortCriteria: sortCriteria.promote(
      field,
      ascending ? SortDirection.ascending : SortDirection.descending,
    ),
    page: 1,
  );

  ProductTypeListQuery withSortCriteria(
    SortCriteria<ProductTypeSortField> value,
  ) => sortCriteria == value ? this : copyWith(sortCriteria: value, page: 1);

  ProductTypeListQuery copyWith({
    String? search,
    ProductTypeStatusFilter? status,
    SortCriteria<ProductTypeSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => ProductTypeListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
