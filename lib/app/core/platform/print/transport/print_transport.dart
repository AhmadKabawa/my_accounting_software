import '../device/printer_profile.dart';
import '../print_payload.dart';
import '../print_result.dart';

/// Sends an encoded payload through one platform transport.
abstract interface class PrintTransport {
  PrinterTransportKind get kind;

  bool get isAvailable;

  Future<PrintResult> send(PrintPayload payload);
}
