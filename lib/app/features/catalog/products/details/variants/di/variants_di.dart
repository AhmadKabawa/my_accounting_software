import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../data/variants_remote_data_source.dart';
import '../data/variants_remote_data_source_impl.dart';
import '../data/variants_repository_impl.dart';
import '../domain/variants_repository.dart';

void registerVariantsDi() {
  sl.registerLazySingleton<VariantsRemoteDataSource>(
    () => VariantsRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<VariantsRepository>(
    () => VariantsRepositoryImpl(sl<VariantsRemoteDataSource>()),
  );
}
