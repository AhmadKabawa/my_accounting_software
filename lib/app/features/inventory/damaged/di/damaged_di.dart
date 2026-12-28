import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';

import '../data/damaged_repository.dart';
import '../domain/damaged_stock_repository.dart';

void initDamagedDI() {
  sl.registerLazySingleton<DamagedStockRepository>(() => DamagedRepository(sl<IApiClient>()));
}
