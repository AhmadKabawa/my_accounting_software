import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../data/accounting_remote.dart';
import '../data/accounting_repository_impl.dart';
import '../domain/accounting_repository.dart';
import '../presentation/accounting_cubit.dart';

void initAccountingDI() {
  sl.registerLazySingleton(() => AccountingRemote(sl<IApiClient>()));
  sl.registerLazySingleton<AccountingRepository>(
    () => AccountingRepositoryImpl(sl<AccountingRemote>()),
  );
  sl.registerFactory(
    () => AccountingCubit(sl<AccountingRepository>(), sl<AccessCubit>()),
  );
}
