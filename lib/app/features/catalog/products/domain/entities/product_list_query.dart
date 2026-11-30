import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum ProductStatusFilter { all, draft, published, archived }
enum ProductSortField { name('name'), createdAt('created_at'); const ProductSortField(this.column); final String column; }

class ProductListQuery extends Equatable implements PagedQuery<ProductListQuery> {
  const ProductListQuery({this.search = '', this.productTypeId, this.brandId, this.status = ProductStatusFilter.all, this.sortField = ProductSortField.name, this.sortAscending = true, this.page = 1, this.pageSize = 25});
  @override final String search;
  final int? productTypeId;
  final int? brandId;
  final ProductStatusFilter status;
  final ProductSortField sortField;
  final bool sortAscending;
  @override final int page;
  @override final int pageSize;
  @override bool get hasActiveFilters => search.isNotEmpty || productTypeId != null || brandId != null || status != ProductStatusFilter.all;
  @override ProductListQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override ProductListQuery withPage(int value) => copyWith(page: value);
  @override ProductListQuery cleared() => ProductListQuery(sortField: sortField, sortAscending: sortAscending, pageSize: pageSize);
  ProductListQuery copyWith({String? search, int? productTypeId, bool clearProductType = false, int? brandId, bool clearBrand = false, ProductStatusFilter? status, ProductSortField? sortField, bool? sortAscending, int? page, int? pageSize}) => ProductListQuery(search: search ?? this.search, productTypeId: clearProductType ? null : productTypeId ?? this.productTypeId, brandId: clearBrand ? null : brandId ?? this.brandId, status: status ?? this.status, sortField: sortField ?? this.sortField, sortAscending: sortAscending ?? this.sortAscending, page: page ?? this.page, pageSize: pageSize ?? this.pageSize);
  @override List<Object?> get props => [search, productTypeId, brandId, status, sortField, sortAscending, page, pageSize];
}
