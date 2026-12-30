import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';

import '../data/opening_remote.dart';
import '../domain/opening_repository.dart';

void initOpeningBalancesDI() {
  sl.registerLazySingleton<OpeningRepository>(
    () => OpeningRemote(
      sl<IApiClient>(),
      setCostPolicy: sl<OpeningCostPolicyRequest>(),
    ),
  );
}
