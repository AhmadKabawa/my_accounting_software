import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum ProductStatusFilter { all, draft, published, archived }

enum ProductSortField {
  name('name'),
  createdAt('created_at'),
  updatedAt('updated_at');

  const ProductSortField(this.column);
  final String column;
}

class ProductListQuery extends Equatable
    implements PagedQuery<ProductListQuery> {
  const ProductListQuery({
    this.search = '',
    this.productTypeId,
    this.productTypeLabel,
    this.brandId,
    this.brandLabel,
    this.status = ProductStatusFilter.all,
    this.sortField = ProductSortField.name,
    this.sortAscending = true,
    this.page = AppConfig.defaultPage,
    this.pageSize = AppConfig.defaultPageSize,
  });
  @override
  final String search;
  final int? productTypeId;
  final String? productTypeLabel;
  final int? brandId;
  final String? brandLabel;
  final ProductStatusFilter status;
  final ProductSortField sortField;
  final bool sortAscending;
  @override
  final int page;
  @override
  final int pageSize;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      productTypeId != null ||
      brandId != null ||
      status != ProductStatusFilter.all;
  @override
  ProductListQuery withSearch(String value) =>
      copyWith(search: value, page: AppConfig.defaultPage);
  @override
  ProductListQuery withPage(int value) => copyWith(page: value);
  @override
  ProductListQuery cleared() => ProductListQuery(
    sortField: sortField,
    sortAscending: sortAscending,
    pageSize: pageSize,
  );
  ProductListQuery copyWith({
    String? search,
    int? productTypeId,
    String? productTypeLabel,
    bool clearProductType = false,
    int? brandId,
    String? brandLabel,
    bool clearBrand = false,
    ProductStatusFilter? status,
    ProductSortField? sortField,
    bool? sortAscending,
    int? page,
    int? pageSize,
  }) => ProductListQuery(
    search: search ?? this.search,
    productTypeId: clearProductType
        ? null
        : productTypeId ?? this.productTypeId,
    productTypeLabel: clearProductType
        ? null
        : productTypeLabel ?? this.productTypeLabel,
    brandId: clearBrand ? null : brandId ?? this.brandId,
    brandLabel: clearBrand ? null : brandLabel ?? this.brandLabel,
    status: status ?? this.status,
    sortField: sortField ?? this.sortField,
    sortAscending: sortAscending ?? this.sortAscending,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  @override
  List<Object?> get props => [
    search,
    productTypeId,
    productTypeLabel,
    brandId,
    brandLabel,
    status,
    sortField,
    sortAscending,
    page,
    pageSize,
  ];
}
