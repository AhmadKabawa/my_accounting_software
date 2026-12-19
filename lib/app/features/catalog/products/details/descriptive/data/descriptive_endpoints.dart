import 'package:accounting_software/app/core/network/api_end_points.dart';

/// Product-level descriptive association endpoints used by the CAT-02 editor.
abstract final class DescriptiveEndpoints {
  static const ageGroups = AppEndpoint('/rest/v1/product_age_groups');
  static const seasons = AppEndpoint('/rest/v1/product_seasons');
  static const collections = AppEndpoint('/rest/v1/product_collections');
  static const sports = AppEndpoint('/rest/v1/product_sports');
  static const tags = AppEndpoint('/rest/v1/product_tags');
  static const materials = AppEndpoint('/rest/v1/product_materials');
  static const fabrics = AppEndpoint('/rest/v1/product_fabrics');
  static const careInstructions = AppEndpoint(
    '/rest/v1/product_care_instructions',
  );
}
