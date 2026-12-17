import '../device/media_spec.dart';
import '../device/printer_role.dart';
import '../device/printer_role_settings.dart';
import '../device/printer_profile.dart';
import '../transport/print_transport.dart';
import '../transport/serial/serial_print_transport.dart';

/// Selects the best configured profile without exposing printer selection UI.
final class PrinterProfileResolver {
  const PrinterProfileResolver({
    required this.serialTransport,
    this.webSerialTransport,
    this.settingsStore,
  });

  final SerialPrintTransport serialTransport;
  final PrintTransport? webSerialTransport;
  final PrinterSettingsStore? settingsStore;

  /// Saved settings are applied only when the configured serial endpoint matches
  /// the active transport. This prevents a stored port choice from silently
  /// sending jobs to a different build-time port.
  Future<PrinterProfile> resolveForRole({
    required PrinterRole role,
    required MediaSpec media,
  }) async {
    final saved = await settingsStore?.read(role);
    if (saved != null) {
      final sameSerialEndpoint = saved.method == PrinterSendMethod.serial &&
          saved.portName != null &&
          saved.portName == serialTransport.configuredPortName &&
          saved.baudRate == serialTransport.configuredBaudRate;
      if (sameSerialEndpoint && serialTransport.isAvailable) {
        return PrinterProfile(
          id: 'saved-${role.name}',
          language: PrinterLanguage.escPos,
          transport: PrinterTransportKind.serial,
          media: media,
          printableWidthDots: saved.printableWidthDots ?? PrinterRoleSettings.defaultPrintableWidthDots,
          cutAfterEachLabel: saved.cutAfterPrint,
        );
      }
      return PrinterProfiles.browser(media);
    }
    if (role == PrinterRole.receipt) return resolve(media);
    return PrinterProfiles.browser(media);
  }

  /// Legacy resolver retained for existing consumers.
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