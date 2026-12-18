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
    this.dpi = 203,
    this.calibrationOffsetXMm = 0,
    this.calibrationOffsetYMm = 0,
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
  final int dpi;
  final double calibrationOffsetXMm;
  final double calibrationOffsetYMm;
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
    dpi,
    calibrationOffsetXMm,
    calibrationOffsetYMm,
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

  static PrinterProfile system(
    MediaSpec media, {
    String? printerName,
    int dpi = 203,
    double calibrationOffsetXMm = 0,
    double calibrationOffsetYMm = 0,
  }) => PrinterProfile(
    id: 'system',
    language: PrinterLanguage.html,
    transport: PrinterTransportKind.system,
    media: media,
    systemPrinterName: printerName,
    dpi: dpi,
    calibrationOffsetXMm: calibrationOffsetXMm,
    calibrationOffsetYMm: calibrationOffsetYMm,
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
