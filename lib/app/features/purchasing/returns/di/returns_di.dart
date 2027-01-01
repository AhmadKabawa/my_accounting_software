import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';

import '../data/return_repository.dart';
import '../domain/purchase_return_repository.dart';

void initReturnsDI() {
  sl.registerLazySingleton<PurchaseReturnRepository>(() => ReturnRepository(sl<IApiClient>(), writes: sl<PendingWrites>()));
}
