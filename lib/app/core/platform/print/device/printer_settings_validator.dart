import 'printer_role_settings.dart';

enum PrinterSettingsValidationError {
  invalidBaudRate,
  invalidDpi,
  invalidPrintableWidth,
  invalidCalibrationOffset,
  missingPort,
  unavailablePort,
  missingSystemPrinter,
  unavailableSystemPrinter,
  unsupportedSystemDialog,
  deviceSnapshotUnavailable,
}

abstract final class PrinterSettingsValidator {
  static PrinterSettingsValidationError? validate(
    PrinterRoleSettings settings, {
    required bool supportsSystemDialog,
    required Iterable<String> availablePorts,
    required Iterable<String> availablePrinters,
    required bool webSerialAvailable,
  }) {
    if (settings.baudRate < 300 || settings.baudRate > 921600) {
      return PrinterSettingsValidationError.invalidBaudRate;
    }
    if (settings.dpi < 72 || settings.dpi > 600) {
      return PrinterSettingsValidationError.invalidDpi;
    }
    if (!settings.calibrationOffsetXMm.isFinite ||
        !settings.calibrationOffsetYMm.isFinite ||
        settings.calibrationOffsetXMm.abs() > 100 ||
        settings.calibrationOffsetYMm.abs() > 100) {
      return PrinterSettingsValidationError.invalidCalibrationOffset;
    }
    final width = settings.printableWidthDots;
    if (width == null || width < 1 || width > 4096) {
      return PrinterSettingsValidationError.invalidPrintableWidth;
    }
    switch (settings.method) {
      case PrinterSendMethod.systemDialog:
        return supportsSystemDialog
            ? null
            : PrinterSettingsValidationError.unsupportedSystemDialog;
      case PrinterSendMethod.systemPrinter:
        final name = settings.systemPrinterName;
        if (name == null || name.trim().isEmpty) {
          return PrinterSettingsValidationError.missingSystemPrinter;
        }
        return availablePrinters.contains(name)
            ? null
            : PrinterSettingsValidationError.unavailableSystemPrinter;
      case PrinterSendMethod.serial:
        if (webSerialAvailable) return null;
        final name = settings.portName;
        if (name == null || name.trim().isEmpty) {
          return PrinterSettingsValidationError.missingPort;
        }
        return availablePorts.contains(name)
            ? null
            : PrinterSettingsValidationError.unavailablePort;
    }
  }
}
