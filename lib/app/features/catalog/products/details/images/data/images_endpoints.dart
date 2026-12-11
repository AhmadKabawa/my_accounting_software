import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductImagesEndpoints {
  static const productImages = AppEndpoint('/rest/v1/product_images');
  static const colorImages = AppEndpoint('/rest/v1/color_images');

  static AppEndpoint storageObject(String path) =>
      AppEndpoint('/storage/v1/object/product-images/$path');
}
