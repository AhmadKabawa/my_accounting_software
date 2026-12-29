import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import '../data/reorder_repository.dart';
import '../data/product_reorder_policy_repository.dart';
import '../domain/product_reorder_repository.dart';

void initReorderDI() {
  sl.registerLazySingleton<ProductReorderRepository>(
    () => ProductReorderPolicyRepository(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ReorderRepository>(
    () => ReorderRepository(
      sl<IApiClient>(),
      preferences: sl<AppSettingsManager>().storage,
    ),
  );
}
