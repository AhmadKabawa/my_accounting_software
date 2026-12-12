import 'package:get_it/get_it.dart';

import 'adapters/print_service_factory.dart';
import 'print.dart';

void registerPrintCore(GetIt locator) {
  locator.registerLazySingleton<PrintService>(createPrintService);
}
