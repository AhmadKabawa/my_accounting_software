import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductsEndpoint {
  static const products = AppEndpoint('/rest/v1/products');
  static const suggestProductModelCode = AppEndpoint(
    '/rest/v1/rpc/suggest_product_model_code',
  );
  static const saveProductDefinition = AppEndpoint(
    '/rest/v1/rpc/save_product_definition_full',
  );
  static const saveProductWithInheritance = AppEndpoint(
    '/rest/v1/rpc/save_product_with_variant_inheritance',
  );
  static AppEndpoint deleteProductImage(String encodedPath) =>
      AppEndpoint('/storage/v1/object/product-images/$encodedPath');
  static const select =
      'id,name,model_code,status,created_at,updated_at,brands(name),product_types(name),product_categories(is_primary,categories(name)),product_variants(count),product_colors(count),product_images(image_url,is_primary)';
}
