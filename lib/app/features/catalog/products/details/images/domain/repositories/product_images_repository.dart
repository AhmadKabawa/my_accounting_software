import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/entities/product_image_entry.dart';

abstract interface class ProductImagesRepository {
  Future<Either<Failure, List<ProductImageEntry>>> loadProductImages(
    int productId,
  );

  Future<Either<Failure, List<ProductImageEntry>>> loadColorImages(
    List<int> productColorIds,
  );

  Future<Either<Failure, String>> uploadImage({
    required ImageUpload image,
    required String storagePath,
  });

  Future<Either<Failure, Set<String>>> readReferencedPaths(int productId);
}
