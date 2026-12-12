import 'package:get_it/get_it.dart';

import 'adapters/print_service_factory.dart';
import 'print.dart';

void registerPrintCore(GetIt locator) {
  if (!locator.isRegistered<PrintService>()) {
    locator.registerLazySingleton<PrintService>(createPrintService);
  }
}
