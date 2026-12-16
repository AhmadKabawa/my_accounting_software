import '../device/media_spec.dart';
import '../device/printer_profile.dart';
import '../transport/serial/serial_print_transport.dart';

/// Selects the best configured profile without exposing printer selection UI.
final class PrinterProfileResolver {
  const PrinterProfileResolver({required this.serialTransport});

  final SerialPrintTransport serialTransport;

  PrinterProfile resolve(MediaSpec media) => serialTransport.isAvailable
      ? PrinterProfiles.escPos480(media)
      : PrinterProfiles.browser(media);
}
