import 'package:equatable/equatable.dart';

import 'media_spec.dart';

/// Output language understood by a printer encoder.
enum PrinterLanguage { html, escPos, tspl }

/// Transport used to dispatch an encoded payload.
enum PrinterTransportKind { browser, system, serial, tcp }

/// Immutable printer capabilities and selected media.
final class PrinterProfile extends Equatable {
  const PrinterProfile({
    required this.id,
    required this.language,
    required this.transport,
    required this.media,
    this.printableWidthDots,
    this.cutAfterEachLabel = false,
    this.serialPortName,
    this.serialBaudRate,
    this.systemPrinterName,
  });

  final String id;
  final PrinterLanguage language;
  final PrinterTransportKind transport;
  final MediaSpec media;
  final int? printableWidthDots;
  final bool cutAfterEachLabel;
  final String? serialPortName;
  final int? serialBaudRate;
  final String? systemPrinterName;

  @override
  List<Object?> get props => [
    id,
    language,
    transport,
    media,
    printableWidthDots,
    cutAfterEachLabel,
    serialPortName,
    serialBaudRate,
    systemPrinterName,
  ];
}

/// Default profiles for browser, system and common ESC/POS print heads.
abstract final class PrinterProfiles {
  static PrinterProfile browser(MediaSpec media) => PrinterProfile(
    id: 'browser',
    language: PrinterLanguage.html,
    transport: PrinterTransportKind.browser,
    media: media,
  );

  static PrinterProfile system(MediaSpec media, {String? printerName}) =>
      PrinterProfile(
        id: 'system',
        language: PrinterLanguage.html,
        transport: PrinterTransportKind.system,
        media: media,
        systemPrinterName: printerName,
      );

  static PrinterProfile escPos480(MediaSpec media) => PrinterProfile(
    id: 'escpos-480',
    language: PrinterLanguage.escPos,
    transport: PrinterTransportKind.serial,
    media: media,
    printableWidthDots: 480,
    cutAfterEachLabel: true,
  );

  static PrinterProfile escPos576(MediaSpec media) => PrinterProfile(
    id: 'escpos-576',
    language: PrinterLanguage.escPos,
    transport: PrinterTransportKind.serial,
    media: media,
    printableWidthDots: 576,
    cutAfterEachLabel: true,
  );
}
