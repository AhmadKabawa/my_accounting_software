import 'package:get_it/get_it.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

import 'print.dart';

void registerPrintCore(GetIt locator) {
  if (locator.isRegistered<StorageService>()) {
    if (!locator.isRegistered<LocalPrintTemplateCache>()) {
      locator.registerLazySingleton<LocalPrintTemplateCache>(
        () => LocalPrintTemplateCache(locator<StorageService>()),
      );
    }
    if (!locator.isRegistered<PrintTemplateRepository>()) {
      locator.registerLazySingleton<PrintTemplateRepository>(
        () => CompositePrintTemplateRepository(cache: locator<LocalPrintTemplateCache>()),
      );
    }
    if (!locator.isRegistered<PrinterSettingsStore>()) {
      locator.registerLazySingleton<PrinterSettingsStore>(
        () => PrinterSettingsStore(locator<StorageService>()),
      );
    }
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
  if (!locator.isRegistered<WebSerialPrintTransport>()) {
    locator.registerLazySingleton<WebSerialPrintTransport>(
      () => const WebSerialPrintTransport(),
    );
  }
  if (!locator.isRegistered<PrintLabelsUseCase>()) {
    locator.registerLazySingleton<PrintLabelsUseCase>(() => PrintLabelsUseCase(
      encoders: [locator<HtmlLabelEncoder>(), locator<EscPosLabelEncoder>()],
      transports: [
        locator<BrowserPrintTransport>(),
        locator<SerialPrintTransport>(),
        locator<WebSerialPrintTransport>(),
      ],
    ));
  }
  if (!locator.isRegistered<PrinterProfileResolver>()) {
    locator.registerLazySingleton<PrinterProfileResolver>(
      () => PrinterProfileResolver(
        serialTransport: locator<SerialPrintTransport>(),
        webSerialTransport: locator<WebSerialPrintTransport>(),
        settingsStore: locator.isRegistered<PrinterSettingsStore>()
            ? locator<PrinterSettingsStore>()
            : null,
      ),
    );
  }
}
