import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/parties/data/parties_remote.dart';
import 'package:accounting_software/app/features/parties/data/parties_repository_impl.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';

void initPartiesDI() {
  sl.registerLazySingleton(() => PartiesRemote(sl<IApiClient>()));
  sl.registerLazySingleton<PartiesRepository>(
    () => PartiesRepositoryImpl(sl<PartiesRemote>()),
  );
}
