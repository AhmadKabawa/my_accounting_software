import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class VariantsEndpoints {
  static const productVariants = AppEndpoint('/rest/v1/product_variants');
  static const units = AppEndpoint('/rest/v1/units');
}
