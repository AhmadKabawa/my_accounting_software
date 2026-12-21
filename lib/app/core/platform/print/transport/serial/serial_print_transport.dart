import '../../device/printer_profile.dart';
import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport.dart';
import 'serial_print_transport_stub.dart'
    if (dart.library.io) 'serial_print_transport_io.dart'
    as platform;

/// Configured serial endpoint operations consumed by the application service.
abstract interface class SerialPrintGateway {
  bool get isAvailable;
  bool get isPlatformSupported;
  String? get configuredPortName;
  int? get configuredBaudRate;
  Future<List<String>> listPorts();

  Future<PrintResult> sendConfigured(
    PrintPayload payload, {
    required String portName,
    required int baudRate,
  });
}

/// Serial printer transport with per-job endpoint selection.
final class SerialPrintTransport implements PrintTransport, SerialPrintGateway {
  const SerialPrintTransport();

  @override
  PrinterTransportKind get kind => PrinterTransportKind.serial;

  @override
  bool get isAvailable => platform.isAvailable && configuredPortName != null;

  @override
  bool get isPlatformSupported => platform.isAvailable;

  @override
  String? get configuredPortName => platform.configuredPortName;

  @override
  int? get configuredBaudRate => platform.configuredBaudRate;

  List<String> get availablePorts => platform.availablePorts;

  @override
  Future<List<String>> listPorts() async => platform.availablePorts;

  @override
  Future<PrintResult> sendConfigured(
    PrintPayload payload, {
    required String portName,
    required int baudRate,
  }) => platform.send(payload, portName: portName, baudRate: baudRate);

  @override
  Future<PrintResult> send(PrintPayload payload) => platform.send(payload);
}
