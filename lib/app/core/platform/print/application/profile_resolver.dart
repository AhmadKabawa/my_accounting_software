import '../device/media_spec.dart';
import '../device/printer_profile.dart';
import '../device/printer_role.dart';
import '../device/printer_role_settings.dart';
import '../transport/print_transport.dart';
import '../transport/serial/serial_print_transport.dart';

/// Resolves a role's persisted printer configuration without UI dependencies.
final class PrinterProfileResolver {
  const PrinterProfileResolver({
    required this.serialTransport,
    this.webSerialTransport,
    this.settingsStore,
  });

  final SerialPrintTransport serialTransport;
  final PrintTransport? webSerialTransport;
  final PrinterSettingsStore? settingsStore;

  Future<PrinterProfile> resolveForRole({
    required PrinterRole role,
    required MediaSpec media,
  }) async {
    final saved = await settingsStore?.read(role);
    if (saved != null) {
      switch (saved.method) {
        case PrinterSendMethod.systemDialog:
          return PrinterProfiles.system(
            media,
            dpi: saved.dpi,
            calibrationOffsetXMm: saved.calibrationOffsetXMm,
            calibrationOffsetYMm: saved.calibrationOffsetYMm,
          );
        case PrinterSendMethod.systemPrinter:
          return PrinterProfiles.system(
            media,
            printerName: saved.systemPrinterName,
            dpi: saved.dpi,
            calibrationOffsetXMm: saved.calibrationOffsetXMm,
            calibrationOffsetYMm: saved.calibrationOffsetYMm,
          );
        case PrinterSendMethod.serial:
          if (saved.portName != null &&
              (serialTransport.isPlatformSupported ||
                  (webSerialTransport?.isAvailable ?? false))) {
            return PrinterProfile(
              id: 'saved-${role.name}',
              language: PrinterLanguage.escPos,
              transport: PrinterTransportKind.serial,
              media: media,
              printableWidthDots:
                  saved.printableWidthDots ??
                  PrinterRoleSettings.defaultPrintableWidthDots,
              cutAfterEachLabel: saved.cutAfterPrint,
              dpi: saved.dpi,
              calibrationOffsetXMm: saved.calibrationOffsetXMm,
              calibrationOffsetYMm: saved.calibrationOffsetYMm,
              serialPortName: saved.portName,
              serialBaudRate: saved.baudRate,
            );
          }
          return PrinterProfiles.system(media);
      }
    }

    // Build-time serial settings remain a compatibility fallback for receipts.
    if (role == PrinterRole.receipt &&
        serialTransport.isAvailable &&
        serialTransport.configuredPortName != null) {
      return PrinterProfile(
        id: 'receipt-build-config',
        language: PrinterLanguage.escPos,
        transport: PrinterTransportKind.serial,
        media: media,
        printableWidthDots: PrinterRoleSettings.defaultPrintableWidthDots,
        serialPortName: serialTransport.configuredPortName,
        serialBaudRate:
            serialTransport.configuredBaudRate ??
            PrinterRoleSettings.defaultBaudRate,
        dpi: PrinterRoleSettings.defaultDpi,
      );
    }
    return PrinterProfiles.system(media);
  }

  /// Legacy resolver retained for existing consumers.
  PrinterProfile resolve(MediaSpec media) {
    final webSerial = webSerialTransport;
    if (webSerial != null &&
        webSerial.isAvailable &&
        media.kind == MediaKind.continuous) {
      return PrinterProfiles.escPos576(media);
    }
    return PrinterProfiles.browser(media);
  }
}
