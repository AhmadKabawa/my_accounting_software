import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/home/data/dashboard_repository_impl.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';

void initHomeDI() {
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(sl<IApiClient>()),
  );
}
