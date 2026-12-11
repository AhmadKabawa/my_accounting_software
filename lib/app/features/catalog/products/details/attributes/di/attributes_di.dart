import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/datasources/product_attributes_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/datasources/product_attributes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/repositories/product_attributes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/repositories/product_attributes_repository.dart';

void registerAttributesDi() {
  if (!sl.isRegistered<ProductAttributesRemoteDataSource>()) {
    sl.registerLazySingleton<ProductAttributesRemoteDataSource>(
      () => ProductAttributesRemoteDataSourceImpl(sl<IApiClient>()),
    );
  }
  if (!sl.isRegistered<ProductAttributesRepository>()) {
    sl.registerLazySingleton<ProductAttributesRepository>(
      () => ProductAttributesRepositoryImpl(
        sl<ProductAttributesRemoteDataSource>(),
      ),
    );
  }
}
