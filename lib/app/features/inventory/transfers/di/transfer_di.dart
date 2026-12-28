import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../../adjustments/data/count_repository.dart';
import '../data/transfer_repository.dart';

void initTransferDI() {
  sl.registerLazySingleton<TransferRepository>(
    () => TransferRepository(sl<IApiClient>(), sl<CountRepository>()),
  );
}
