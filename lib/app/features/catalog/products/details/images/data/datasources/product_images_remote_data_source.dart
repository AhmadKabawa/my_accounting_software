import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/entities/product_image_entry.dart';

abstract interface class ProductImagesRemoteDataSource {
  Future<ApiResult<List<ProductImageEntry>>> loadProductImages(int productId);
  Future<ApiResult<List<ProductImageEntry>>> loadColorImages(
    List<int> productColorIds,
  );
  Future<ApiResult<String>> uploadImage({
    required ImageUpload image,
    required String storagePath,
  });
  Future<ApiResult<Set<String>>> readReferencedPaths(int productId);
}
