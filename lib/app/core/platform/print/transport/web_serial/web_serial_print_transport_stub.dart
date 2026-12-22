import '../../device/printer_role.dart';
import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport_failure.dart';

bool get isAvailable => false;

Future<({int? vendorId, int? productId})?> requestPort(
  PrinterRole role,
) async => null;

Future<PrintResult> send(
  PrintPayload payload, {
  int? baudRate,
  PrinterRole? role,
  int? usbVendorId,
  int? usbProductId,
}) async =>
    PrintFailed(const PrintTransportException(PrintFailureKind.disconnected));
