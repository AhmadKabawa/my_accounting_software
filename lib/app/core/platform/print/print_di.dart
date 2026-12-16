import 'package:get_it/get_it.dart';

import 'adapters/print_service_factory.dart';
import 'application/print_labels_use_case.dart';
import 'application/profile_resolver.dart';
import 'encoding/escpos/escpos_label_encoder.dart';
import 'encoding/html/html_label_encoder.dart';
import 'transport/browser_print_transport.dart';
import 'transport/serial/serial_print_transport.dart';
import 'print.dart';

void registerPrintCore(GetIt locator) {
  if (!locator.isRegistered<PrintService>()) {
    locator.registerLazySingleton<PrintService>(createPrintService);
  }
  if (!locator.isRegistered<HtmlLabelEncoder>()) {
    locator.registerLazySingleton<HtmlLabelEncoder>(
      () => const HtmlLabelEncoder(),
    );
  }
  if (!locator.isRegistered<EscPosLabelEncoder>()) {
    locator.registerLazySingleton<EscPosLabelEncoder>(
      () => EscPosLabelEncoder(),
    );
  }
  if (!locator.isRegistered<BrowserPrintTransport>()) {
    locator.registerLazySingleton<BrowserPrintTransport>(
      () => const BrowserPrintTransport(),
    );
  }
  if (!locator.isRegistered<SerialPrintTransport>()) {
    locator.registerLazySingleton<SerialPrintTransport>(
      () => const SerialPrintTransport(),
    );
  }
  if (!locator.isRegistered<PrintLabelsUseCase>()) {
    locator.registerLazySingleton<PrintLabelsUseCase>(() => PrintLabelsUseCase(
      encoders: [locator<HtmlLabelEncoder>(), locator<EscPosLabelEncoder>()],
      transports: [
        locator<BrowserPrintTransport>(),
        locator<SerialPrintTransport>(),
      ],
    ));
  }
  if (!locator.isRegistered<PrinterProfileResolver>()) {
    locator.registerLazySingleton<PrinterProfileResolver>(
      () => PrinterProfileResolver(
        serialTransport: locator<SerialPrintTransport>(),
      ),
    );
  }
}
