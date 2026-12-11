import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/datasources/product_images_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/entities/product_image_entry.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';

class ProductImagesRepositoryImpl
    with RepositoryExecutor
    implements ProductImagesRepository {
  const ProductImagesRepositoryImpl(this._remote);

  final ProductImagesRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<ProductImageEntry>>> loadProductImages(
    int productId,
  ) => execute(
    () async => (await _remote.loadProductImages(productId)).toEither(),
  );

  @override
  Future<Either<Failure, List<ProductImageEntry>>> loadColorImages(
    List<int> productColorIds,
  ) => execute(
    () async => (await _remote.loadColorImages(productColorIds)).toEither(),
  );

  @override
  Future<Either<Failure, String>> uploadImage({
    required ImageUpload image,
    required String storagePath,
  }) => execute(
    () async => (await _remote.uploadImage(
      image: image,
      storagePath: storagePath,
    )).toEither(),
  );

  @override
  Future<Either<Failure, Set<String>>> readReferencedPaths(int productId) =>
      execute(
        () async => (await _remote.readReferencedPaths(productId)).toEither(),
      );
}
