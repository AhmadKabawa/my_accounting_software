import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../data/print_template_remote_data_source.dart';

void initPrintTemplatesDI() {
  if (!sl.isRegistered<PrintTemplateRemoteSource>()) {
    sl.registerLazySingleton<PrintTemplateRemoteSource>(
      () => PrintTemplateRemoteDataSource(sl<IApiClient>()),
    );
  }
}
