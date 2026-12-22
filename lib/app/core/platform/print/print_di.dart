import 'package:get_it/get_it.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/prefs_storage_service.dart';

import 'print.dart';

void registerPrintStorage(GetIt locator) {
  if (!locator.isRegistered<PrintStorageImageAssetResolver>() &&
      locator.isRegistered<IApiClient>()) {
    locator.registerLazySingleton<PrintStorageImageAssetResolver>(
      () => PrintStorageImageAssetResolver(locator<IApiClient>()),
    );
  }
}

void registerPrintCore(GetIt locator) {
  if (!locator.isRegistered<LocalPrintTemplateCache>()) {
    locator.registerLazySingleton<LocalPrintTemplateCache>(
      () => LocalPrintTemplateCache(locator<PrefsStorageService>()),
    );
  }
  if (!locator.isRegistered<PrintTemplateRepository>()) {
    locator.registerLazySingleton<PrintTemplateRepository>(
      () => CompositePrintTemplateRepository(
        cache: locator<LocalPrintTemplateCache>(),
        remote: locator.isRegistered<PrintTemplateRemoteSource>()
            ? locator<PrintTemplateRemoteSource>()
            : null,
      ),
    );
  }
  if (!locator.isRegistered<PrinterSettingsStore>()) {
    locator.registerLazySingleton<PrinterSettingsStore>(
      () => PrinterSettingsStore(locator<PrefsStorageService>()),
    );
  }
  if (!locator.isRegistered<PrinterDeviceCatalog>()) {
    locator.registerLazySingleton<PrinterDeviceCatalog>(
      () => PrinterDeviceCatalog(
        systemTransport: locator<SystemPrintTransport>(),
        serialTransport: locator<SerialPrintTransport>(),
        webSerialTransport: locator<WebSerialPrintTransport>(),
      ),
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
  if (!locator.isRegistered<PrintTemplateRenderer>()) {
    locator.registerLazySingleton<PrintTemplateRenderer>(
      () => PrintTemplateRenderer(
        referenceResolver:
            locator.isRegistered<PrintStorageImageAssetResolver>()
            ? locator<PrintStorageImageAssetResolver>().resolveReference
            : null,
      ),
    );
  }
  if (!locator.isRegistered<PdfPrintDocumentEncoder>()) {
    locator.registerLazySingleton<PdfPrintDocumentEncoder>(
      () => PdfPrintDocumentEncoder(),
    );
  }
  if (!locator.isRegistered<EscPosImageEncoder>()) {
    locator.registerLazySingleton<EscPosImageEncoder>(
      () => EscPosImageEncoder(),
    );
  }
  if (!locator.isRegistered<SystemPrintTransport>()) {
    locator.registerLazySingleton<SystemPrintTransport>(
      () => const PrintingSystemPrintTransport(),
    );
  }
  if (!locator.isRegistered<PrintDocumentService>()) {
    locator.registerLazySingleton<PrintDocumentService>(
      () => PrintDocumentService(
        renderer: locator<PrintTemplateRenderer>(),
        pdfEncoder: locator<PdfPrintDocumentEncoder>(),
        escPosEncoder: locator<EscPosImageEncoder>(),
        settingsStore: locator<PrinterSettingsStore>(),
        serialTransport: locator<SerialPrintTransport>(),
        webSerialTransport: locator<WebSerialPrintTransport>(),
        systemTransport: locator<SystemPrintTransport>(),
      ),
    );
  }
  if (!locator.isRegistered<PrinterProfileResolver>()) {
    locator.registerLazySingleton<PrinterProfileResolver>(
      () => PrinterProfileResolver(
        serialTransport: locator<SerialPrintTransport>(),
        webSerialTransport: locator<WebSerialPrintTransport>(),
        settingsStore: locator<PrinterSettingsStore>(),
      ),
    );
  }
}
