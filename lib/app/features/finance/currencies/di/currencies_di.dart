import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/currencies/data/datasources/currencies_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/currencies/data/datasources/currencies_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/finance/currencies/data/repositories/currencies_repository_impl.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currencies_list_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currency_form_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
void initCurrenciesDI(){
 sl.registerLazySingleton<CurrenciesRemoteDataSource>(()=>CurrenciesRemoteDataSourceImpl(sl<IApiClient>()));
 sl.registerLazySingleton<CurrenciesRepository>(()=>CurrenciesRepositoryImpl(sl<CurrenciesRemoteDataSource>()));
 sl.registerFactory(()=>CurrenciesListCubit(repository:sl<CurrenciesRepository>(),flashMessages:sl()));
 sl.registerFactory(()=>CurrencyFormCubit(repository:sl<CurrenciesRepository>(),flashMessages:sl()));
 sl.registerFactory(()=>CountryPickerCubit(sl<IApiClient>()));
}