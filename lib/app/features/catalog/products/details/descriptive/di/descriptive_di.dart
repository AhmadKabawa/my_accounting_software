import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/datasources/product_descriptive_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/datasources/product_descriptive_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/repositories/product_descriptive_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/repositories/product_descriptive_repository.dart';

void registerDescriptiveDi() {
  if (!sl.isRegistered<ProductDescriptiveRemoteDataSource>()) {
    sl.registerLazySingleton<ProductDescriptiveRemoteDataSource>(
      () => ProductDescriptiveRemoteDataSourceImpl(sl<IApiClient>()),
    );
  }
  if (!sl.isRegistered<ProductDescriptiveRepository>()) {
    sl.registerLazySingleton<ProductDescriptiveRepository>(
      () => ProductDescriptiveRepositoryImpl(
        sl<ProductDescriptiveRemoteDataSource>(),
      ),
    );
  }
}
