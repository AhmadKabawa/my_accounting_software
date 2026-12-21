import '../transport/print_transport.dart';
import '../transport/serial/serial_print_transport.dart';
import '../transport/system_print_transport.dart';

final class PrinterDeviceSnapshot {
  const PrinterDeviceSnapshot({
    required this.supportsSystemDialog,
    required this.supportsDirectPrint,
    required this.printers,
    required this.ports,
    required this.webSerialAvailable,
  });

  final bool supportsSystemDialog;
  final bool supportsDirectPrint;
  final List<String> printers;
  final List<String> ports;
  final bool webSerialAvailable;
}

/// Reads the capabilities and discoverable endpoints for the current device.
/// A failed discovery is allowed to propagate so callers can show a failure
/// state instead of silently presenting an incomplete device list.
final class PrinterDeviceCatalog {
  const PrinterDeviceCatalog({
    required SystemPrintTransport systemTransport,
    required SerialPrintGateway serialTransport,
    required PrintTransport webSerialTransport,
  }) : _system = systemTransport,
       _serial = serialTransport,
       _webSerial = webSerialTransport;

  final SystemPrintTransport _system;
  final SerialPrintGateway _serial;
  final PrintTransport _webSerial;

  Future<PrinterDeviceSnapshot> load() async {
    final dialog = await _system.supportsSystemDialog;
    final direct = await _system.supportsDirectPrint;
    final printers = direct ? await _system.listPrinters() : const <String>[];
    final ports = _serial.isPlatformSupported
        ? await _serial.listPorts()
        : const <String>[];
    return PrinterDeviceSnapshot(
      supportsSystemDialog: dialog,
      supportsDirectPrint: direct,
      printers: List.unmodifiable(printers),
      ports: List.unmodifiable(ports),
      webSerialAvailable: !_serial.isPlatformSupported && _webSerial.isAvailable,
    );
  }
}
