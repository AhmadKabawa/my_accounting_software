import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/countries/data/datasources/countries_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/countries/data/datasources/countries_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/countries/data/repositories/countries_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/repositories/countries_repository.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/countries_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/country_form_cubit.dart';

void initCountriesDI() {
  sl.registerLazySingleton<CountriesRemoteDataSource>(
    () => CountriesRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CountriesRepository>(
    () => CountriesRepositoryImpl(sl<CountriesRemoteDataSource>()),
  );
  sl.registerFactory(
    () => CountriesListCubit(
      repository: sl<CountriesRepository>(),
      flashMessages: sl(),
    ),
  );
  sl.registerFactory(
    () => CountryFormCubit(
      repository: sl<CountriesRepository>(),
      flashMessages: sl(),
    ),
  );
}
