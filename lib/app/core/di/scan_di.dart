import 'package:get_it/get_it.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/platform/scan/scan_service_factory.dart';

void registerScanCore() {
  final locator = GetIt.instance;
  if (!locator.isRegistered<ScanService>()) {
    locator.registerLazySingleton<ScanService>(ScanServiceFactory.create);
  }
}
