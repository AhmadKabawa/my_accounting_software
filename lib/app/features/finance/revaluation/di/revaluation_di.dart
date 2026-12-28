import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';

import '../data/revaluation_remote.dart';
import '../domain/revaluation_repository.dart';

void initRevaluationDI() {
  sl.registerLazySingleton<RevaluationRepository>(
    () => RevaluationRemote(sl<IApiClient>()),
  );
}
