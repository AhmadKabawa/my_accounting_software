import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/datasources/product_images_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/datasources/product_images_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/repositories/product_images_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';

void registerImagesDi() {
  if (!sl.isRegistered<ProductImagesRemoteDataSource>()) {
    sl.registerLazySingleton<ProductImagesRemoteDataSource>(
      () => ProductImagesRemoteDataSourceImpl(sl<IApiClient>()),
    );
  }
  if (!sl.isRegistered<ProductImagesRepository>()) {
    sl.registerLazySingleton<ProductImagesRepository>(
      () => ProductImagesRepositoryImpl(sl<ProductImagesRemoteDataSource>()),
    );
  }
}
