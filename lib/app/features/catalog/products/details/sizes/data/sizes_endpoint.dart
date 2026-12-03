import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductSizesEndpoint {
  static const groups = AppEndpoint('/rest/v1/size_groups');
  static const sizes = AppEndpoint('/rest/v1/sizes');
  static const products = AppEndpoint('/rest/v1/products');
  static const productGenders = AppEndpoint('/rest/v1/product_genders');
  static const typeGroups = AppEndpoint('/rest/v1/product_type_size_groups');
  static const productGroups = AppEndpoint('/rest/v1/product_size_groups');
  static const productSizes = AppEndpoint('/rest/v1/product_sizes');
  static const variants = AppEndpoint('/rest/v1/product_variants');
}
