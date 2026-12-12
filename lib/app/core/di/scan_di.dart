import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/platform/scan/scan_service_factory.dart';

void registerScanCore() {
  if (!sl.isRegistered<ScanService>()) {
    sl.registerLazySingleton<ScanService>(ScanServiceFactory.create);
  }
}
