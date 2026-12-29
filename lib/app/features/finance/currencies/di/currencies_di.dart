import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/currencies/data/repositories/currency_country_lookup_impl.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currency_country_lookup.dart';
import 'package:accounting_software/app/features/finance/currencies/data/datasources/currencies_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/currencies/data/datasources/currencies_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/finance/currencies/data/repositories/currencies_repository_impl.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/create_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/update_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/set_currency_active_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currencies_list_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currency_form_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

void initCurrenciesDI() {
  sl.registerLazySingleton<CurrenciesRemoteDataSource>(
    () => CurrenciesRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CurrenciesRepository>(
    () => CurrenciesRepositoryImpl(sl<CurrenciesRemoteDataSource>()),
  );
  sl.registerLazySingleton(() => GetCurrenciesUseCase(sl()));
  sl.registerLazySingleton(() => CreateCurrencyUseCase(sl()));
  sl.registerLazySingleton(() => UpdateCurrencyUseCase(sl()));
  sl.registerLazySingleton(() => SetCurrencyActiveUseCase(sl()));
  sl.registerFactory(
    () => CurrenciesListCubit(
      getCurrencies: sl(),
      setCurrencyActive: sl(),
      flashMessages: sl(),
    ),
  );
  sl.registerFactory(
    () => CurrencyFormCubit(
      createCurrency: sl(),
      updateCurrency: sl(),
      flashMessages: sl(),
    ),
  );
  sl.registerLazySingleton<CurrencyCountryLookup>(
    () => CurrencyCountryLookupImpl(sl<IApiClient>()),
  );
  sl.registerFactory(() => CountryPickerCubit(sl<CurrencyCountryLookup>()));
  sl.registerFactory(() => CurrencyOptionsCubit(
    sl<GetCurrenciesUseCase>(),
    sl<AccessCubit>(),
  ));
}
