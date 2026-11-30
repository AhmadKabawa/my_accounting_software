import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';

abstract final class ProductsRoutes {
  static const products = RouteItem('/catalog/products', 'catalog.products');
  static const List<RouteItem> all = [products];

  static ProductListQuery fromQueryParameters(Map<String, String> parameters) {
    final page = int.tryParse(parameters['page'] ?? '') ?? 1;
    final requestedPageSize = int.tryParse(parameters['pageSize'] ?? '') ?? 25;
    final pageSize = const [10, 25, 50, 100].contains(requestedPageSize)
        ? requestedPageSize
        : 25;
    return ProductListQuery(
      search: parameters['search'] ?? '',
      productTypeId: int.tryParse(parameters['productType'] ?? ''),
      productTypeLabel: parameters['productTypeLabel'],
      brandId: int.tryParse(parameters['brand'] ?? ''),
      brandLabel: parameters['brandLabel'],
      status: ProductStatusFilter.values.firstWhere(
        (value) => value.name == parameters['status'],
        orElse: () => ProductStatusFilter.all,
      ),
      sortField: ProductSortField.values.firstWhere(
        (value) => value.name == parameters['sortField'],
        orElse: () => ProductSortField.name,
      ),
      sortAscending: parameters['sortAscending'] != 'false',
      page: page < 1 ? 1 : page,
      pageSize: pageSize,
    );
  }

  static Map<String, String> queryParameters(ProductListQuery query) => {
    if (query.search.isNotEmpty) 'search': query.search,
    if (query.productTypeId != null) 'productType': query.productTypeId.toString(),
    if (query.productTypeLabel != null) 'productTypeLabel': query.productTypeLabel!,
    if (query.brandId != null) 'brand': query.brandId.toString(),
    if (query.brandLabel != null) 'brandLabel': query.brandLabel!,
    if (query.status != ProductStatusFilter.all) 'status': query.status.name,
    if (query.sortField != ProductSortField.name) 'sortField': query.sortField.name,
    if (!query.sortAscending) 'sortAscending': 'false',
    if (query.page != 1) 'page': query.page.toString(),
    if (query.pageSize != 25) 'pageSize': query.pageSize.toString(),
  };
}
