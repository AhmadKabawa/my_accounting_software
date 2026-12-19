import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductDraftEndpoints {
  static const create = AppEndpoint('/rest/v1/rpc/create_product_draft');
  static const products = AppEndpoint('/rest/v1/products');
  static const brands = AppEndpoint('/rest/v1/brands');
}
