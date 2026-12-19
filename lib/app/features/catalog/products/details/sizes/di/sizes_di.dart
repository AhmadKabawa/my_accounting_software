import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/data/sizes_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/data/sizes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/data/sizes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';

void registerSizesDi() {
  sl.registerLazySingleton<SizesRemoteDataSource>(
    () => SizesRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<SizesRepository>(
    () => SizesRepositoryImpl(sl<SizesRemoteDataSource>()),
  );
}
