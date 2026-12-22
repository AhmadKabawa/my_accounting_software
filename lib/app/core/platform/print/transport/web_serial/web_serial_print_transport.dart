import '../../device/printer_profile.dart';
import '../../device/printer_role.dart';
import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport.dart';
import 'web_serial_print_transport_stub.dart'
    if (dart.library.js_interop) 'web_serial_print_transport_web.dart'
    as platform;

/// Browser Web Serial transport for ESC/POS printers that expose a COM port.
///
/// It is opt-in at build time (`--dart-define=PRINT_WEB_SERIAL=true`) and only
/// available in browsers that implement `navigator.serial`. On every other
/// platform it reports itself as unavailable.
final class WebSerialPrintTransport implements PrintTransport {
  const WebSerialPrintTransport();

  @override
  PrinterTransportKind get kind => PrinterTransportKind.serial;

  @override
  bool get isAvailable => platform.isAvailable;

  Future<({int? vendorId, int? productId})?> requestPort(PrinterRole role) =>
      platform.requestPort(role);

  Future<PrintResult> sendConfigured(
    PrintPayload payload, {
    required int baudRate,
    PrinterRole? role,
    int? usbVendorId,
    int? usbProductId,
  }) => platform.send(
    payload,
    baudRate: baudRate,
    role: role,
    usbVendorId: usbVendorId,
    usbProductId: usbProductId,
  );

  @override
  Future<PrintResult> send(PrintPayload payload) => platform.send(payload);
}
