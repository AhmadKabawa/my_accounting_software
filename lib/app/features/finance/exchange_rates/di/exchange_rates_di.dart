import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/datasources/exchange_rates_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/datasources/exchange_rates_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/repositories/exchange_rates_repository_impl.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/get_exchange_rates_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/get_latest_approved_exchange_rates_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/create_exchange_rate_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/set_exchange_rate_approval_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rate_form_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

void initExchangeRatesDI() {
  sl.registerLazySingleton<ExchangeRatesRemoteDataSource>(
    () => ExchangeRatesRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ExchangeRatesRepository>(
    () => ExchangeRatesRepositoryImpl(sl<ExchangeRatesRemoteDataSource>()),
  );
  sl.registerLazySingleton(() => GetExchangeRatesUseCase(sl()));
  sl.registerLazySingleton(() => GetLatestApprovedExchangeRatesUseCase(sl()));
  sl.registerLazySingleton(() => CreateExchangeRateUseCase(sl()));
  sl.registerLazySingleton(() => SetExchangeRateApprovalUseCase(sl()));
  sl.registerFactory(
    () => ExchangeRatesListCubit(
      getRates: sl(),
      setApproval: sl(),
      flashMessages: sl(),
    ),
  );
  sl.registerFactory(
    () => ExchangeRateFormCubit(createRate: sl(), flashMessages: sl()),
  );
  sl.registerFactory(
    () => LatestRatesCubit(sl<GetLatestApprovedExchangeRatesUseCase>()),
  );
  sl.registerFactory(
    () => CurrencyOptionsCubit(
      sl<GetCurrenciesUseCase>(),
      sl<AccessCubit>(),
    ),
  );
}
