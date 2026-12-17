import '../device/media_spec.dart';
import '../device/printer_profile.dart';
import '../transport/print_transport.dart';
import '../transport/serial/serial_print_transport.dart';

/// Selects the best configured profile without exposing printer selection UI.
final class PrinterProfileResolver {
  const PrinterProfileResolver({
    required this.serialTransport,
    this.webSerialTransport,
  });

  final SerialPrintTransport serialTransport;

  /// Optional browser Web Serial transport; used for continuous rolls only.
  final PrintTransport? webSerialTransport;

  PrinterProfile resolve(MediaSpec media) {
    if (serialTransport.isAvailable) return PrinterProfiles.escPos480(media);
    final webSerial = webSerialTransport;
    if (webSerial != null &&
        webSerial.isAvailable &&
        media.kind == MediaKind.continuous) {
      return PrinterProfiles.escPos576(media);
    }
    return PrinterProfiles.browser(media);
  }
}
