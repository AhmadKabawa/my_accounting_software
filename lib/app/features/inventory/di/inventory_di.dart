import 'package:accounting_software/app/features/inventory/data/dashboard_read.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_dashboard.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/inventory/data/inventory_repository.dart';

import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import '../adjustments/data/count_repository.dart';

import '../transfers/di/transfer_di.dart';
import '../damaged/di/damaged_di.dart';

void initInventoryDI() {
  initTransferDI();
  initDamagedDI();
  sl.registerLazySingleton<StockReader>(() => DashboardRead(sl<IApiClient>()));
  sl.registerLazySingleton<InventoryRepository>(
    () => InventoryRepository(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CountRepository>(
    () => CountRepository(
      sl<IApiClient>(),
      preferences: sl<AppSettingsManager>().storage,
    ),
  );
}
