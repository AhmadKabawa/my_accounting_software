import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductAttributesEndpoints {
  static const attributes = AppEndpoint('/rest/v1/attributes');
  static const typeDefinitions = AppEndpoint(
    '/rest/v1/v_product_type_attribute_defs',
  );
  static const productAttributes = AppEndpoint('/rest/v1/v_product_attributes');
  static const productOptionValues = AppEndpoint(
    '/rest/v1/product_option_values',
  );
  static const optionSets = AppEndpoint('/rest/v1/option_sets');
  static const options = AppEndpoint('/rest/v1/options');
  static const units = AppEndpoint('/rest/v1/units');
}
