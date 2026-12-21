import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/balances/data/balances_remote.dart';
import 'package:accounting_software/app/features/finance/balances/data/balances_repository_impl.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balances_repository.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_cubit.dart';

void initBalancesDI() {
  sl.registerLazySingleton(() => BalancesRemote(sl<IApiClient>()));
  sl.registerLazySingleton<BalancesRepository>(() => BalancesRepositoryImpl(sl<BalancesRemote>()));
  sl.registerFactory(() => BalancesCubit(sl<BalancesRepository>(), sl<AccessCubit>(), sl<FlashMessages>()));
}
