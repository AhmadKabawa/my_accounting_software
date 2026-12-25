import 'package:accounting_software/app/core/foundation/product_tasks/product_market_cost_remote_data_source.dart';
import '../data/product_market_cost_remote_data_source_impl.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/costs/data/costs_remote_data_source.dart';
import 'package:accounting_software/app/features/costs/data/costs_repository_impl.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_history_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import '../data/product_cost_list_remote.dart';
import '../data/cost_fx_remote.dart';
import '../domain/product_cost_list_repository.dart';
import '../presentation/cubit/product_cost_list_cubit.dart';

void initCostsDI() {
  sl.registerLazySingleton<ProductCostListRepository>(
    () => ProductCostListRemote(sl<IApiClient>()),
  );
  sl.registerFactory(
    () => ProductCostListCubit(
      sl<ProductCostListRepository>(),
      flashMessages: sl(),
    ),
  );
  sl.registerLazySingleton<ProductMarketCostRemoteDataSource>(
    () => ProductMarketCostRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CostsRemoteDataSource>(
    () => CostsRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CostsRepository>(
    () => CostsRepositoryImpl(sl<CostsRemoteDataSource>()),
  );
  sl.registerFactory(() => CostsFormCubit(sl<CostsRepository>(), fxRepository: CostFxRemote(sl<IApiClient>())));
  sl.registerFactory(
    () => CostsHistoryCubit(
      repository: sl<CostsRepository>(),
      flashMessages: sl(),
    ),
  );
  sl.registerFactory(
    () =>
        CostsListCubit(repository: sl<CostsRepository>(), flashMessages: sl()),
  );
}
