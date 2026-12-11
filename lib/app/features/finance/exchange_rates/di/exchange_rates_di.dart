import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/datasources/exchange_rates_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/datasources/exchange_rates_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/repositories/exchange_rates_repository_impl.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rate_form_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
void initExchangeRatesDI(){
 sl.registerLazySingleton<ExchangeRatesRemoteDataSource>(()=>ExchangeRatesRemoteDataSourceImpl(sl<IApiClient>()));
 sl.registerLazySingleton<ExchangeRatesRepository>(()=>ExchangeRatesRepositoryImpl(sl<ExchangeRatesRemoteDataSource>()));
 sl.registerFactory(()=>ExchangeRatesListCubit(repository:sl<ExchangeRatesRepository>(),flashMessages:sl()));
 sl.registerFactory(()=>ExchangeRateFormCubit(repository:sl<ExchangeRatesRepository>(),flashMessages:sl()));
 sl.registerFactory(()=>LatestRatesCubit(sl<ExchangeRatesRepository>()));
 sl.registerFactory(()=>CurrencyOptionsCubit(sl<IApiClient>()));
}