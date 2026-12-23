import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';

abstract final class ProductsRoutes {
  static const products = RouteItem('/catalog/products', 'catalog.products');
  static const newProduct = RouteItem(
    '/catalog/products/new',
    'catalog.products.new',
  );
  static const productDetails = RouteItem(
    '/catalog/products/:id',
    'catalog.products.details',
  );
  static const productTask = RouteItem(
    '/catalog/products/:id/tasks/:module',
    'catalog.products.task',
  );
  static const productQuickSetup = RouteItem(
    '/catalog/products/:id/quick-setup',
    'catalog.products.quick-setup',
  );
  static String productQuickSetupPath(int id) =>
      '/catalog/products/$id/quick-setup';
  static String get quickCreatePath => '${newProduct.path}?quick=1';
  static String productTaskPath(int id, String module, {int? variantId}) => Uri(
    path: '/catalog/products/$id/tasks/${Uri.encodeComponent(module)}',
    queryParameters: variantId == null ? null : {'scope': 'variant:$variantId'},
  ).toString();
  static const List<RouteItem> all = [products];

  static String productDetailsPath(int id) => '/catalog/products/$id';

  static ProductListQuery fromQueryParameters(Map<String, String> parameters) {
    final page =
        int.tryParse(parameters['page'] ?? '') ?? AppConfig.defaultPage;
    final requestedPageSize = int.tryParse(parameters['pageSize'] ?? '');
    final pageSize = AppConfig.resolvePageSize(requestedPageSize);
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
      page: page < AppConfig.defaultPage ? AppConfig.defaultPage : page,
      pageSize: pageSize,
    );
  }

  static Map<String, String> queryParameters(ProductListQuery query) {
    final parameters = <String, String>{};
    if (query.search.isNotEmpty) parameters['search'] = query.search;
    if (query.productTypeId != null) {
      parameters['productType'] = query.productTypeId.toString();
    }
    final productTypeLabel = query.productTypeLabel;
    if (productTypeLabel != null) {
      parameters['productTypeLabel'] = productTypeLabel;
    }
    if (query.brandId != null) parameters['brand'] = query.brandId.toString();
    final brandLabel = query.brandLabel;
    if (brandLabel != null) parameters['brandLabel'] = brandLabel;
    if (query.status != ProductStatusFilter.all) {
      parameters['status'] = query.status.name;
    }
    if (query.sortField != ProductSortField.name) {
      parameters['sortField'] = query.sortField.name;
    }
    if (!query.sortAscending) parameters['sortAscending'] = 'false';
    if (query.page != AppConfig.defaultPage) {
      parameters['page'] = query.page.toString();
    }
    if (query.pageSize != AppConfig.defaultPageSize) {
      parameters['pageSize'] = query.pageSize.toString();
    }
    return parameters;
  }
}
