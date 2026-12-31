import '../data/portal_catalog_repository_impl.dart';
import '../domain/portal_catalog_repository.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../data/portal_rpc.dart';
import '../data/portal_settings_repository_impl.dart';
import '../domain/portal_settings_repository.dart';
import '../data/portal_cart_repository_impl.dart';
import '../domain/portal_cart_repository.dart';

void initPortalDI() {
  sl.registerLazySingleton<PortalCartRepository>(
    () => PortalCartRepositoryImpl(sl<PortalRpc>()),
  );

  sl.registerLazySingleton<PortalCatalogRepository>(
    () => PortalCatalogRepositoryImpl(sl<PortalRpc>()),
  );
  sl.registerLazySingleton<PortalRpc>(() => PortalRpc(sl<IApiClient>()));
  sl.registerLazySingleton<PortalSettingsRepository>(
    () => PortalSettingsRepositoryImpl(sl<PortalRpc>()),
  );
}
