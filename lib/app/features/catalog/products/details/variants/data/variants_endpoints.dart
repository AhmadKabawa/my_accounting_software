import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class VariantsEndpoints {
  static const productVariants = AppEndpoint('/rest/v1/product_variants');
  static const units = AppEndpoint('/rest/v1/units');
  static const productTypeOptionSets = AppEndpoint('/rest/v1/product_type_option_sets');
  static const products = AppEndpoint('/rest/v1/products');
  static const productColors = AppEndpoint('/rest/v1/product_colors');
  static const productSizes = AppEndpoint('/rest/v1/product_sizes');
}
