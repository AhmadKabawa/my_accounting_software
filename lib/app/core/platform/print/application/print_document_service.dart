import 'dart:typed_data';

import '../transport/web_serial/web_serial_print_transport.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import '../compose/print_composer.dart';
import '../device/printer_role.dart';
import '../device/printer_role_settings.dart';
import '../encoding/escpos/escpos_image_encoder.dart';
import '../encoding/pdf/pdf_print_document_encoder.dart';
import '../print_payload.dart';
import '../print_result.dart';
import '../render/print_template_renderer.dart';
import '../transport/print_transport.dart';
import '../transport/print_transport_failure.dart';
import '../transport/serial/serial_print_transport.dart';
import '../transport/system_print_transport.dart';

sealed class PrintDocumentOutcome {
  const PrintDocumentOutcome();
}

final class Sent extends PrintDocumentOutcome {
  const Sent();
}

final class DialogOpened extends PrintDocumentOutcome {
  const DialogOpened();
}

final class Cancelled extends PrintDocumentOutcome {
  const Cancelled();
}

final class Blocked extends PrintDocumentOutcome {
  const Blocked(this.issues);

  final List<PrintLayoutIssue> issues;
}

final class Unsupported extends PrintDocumentOutcome {
  const Unsupported(this.reason);

  final String reason;
}

final class Failed extends PrintDocumentOutcome {
  const Failed(this.kind, this.error, {this.failedPageIndex});

  final PrintFailureKind kind;
  final Object error;
  final int? failedPageIndex;
}

/// Coordinates rendering and transport dispatch for composed documents.
final class PrintDocumentService {
  const PrintDocumentService({
    required this.renderer,
    required this.pdfEncoder,
    required this.escPosEncoder,
    required this.settingsStore,
    required this.serialTransport,
    required this.systemTransport,
    this.webSerialTransport,
  });

  final PrintTemplateRenderer renderer;
  final PdfPrintDocumentEncoder pdfEncoder;
  final EscPosImageEncoder escPosEncoder;
  final PrinterSettingsStore settingsStore;
  final SerialPrintGateway serialTransport;
  final SystemPrintTransport systemTransport;
  final PrintTransport? webSerialTransport;

  Future<RenderedPrintDocument> preview(
    ComposedDocument document, {
    bool includeRaster = true,
  }) async {
    final settings = await settingsForRole(document.template.printerRole);
    return _render(document, settings, includeRaster: includeRaster);
  }

  /// Uses stationery for opted-in reports without dispatching to a printer.
  Future<Uint8List> exportPdf(ComposedDocument document) async {
    final rendered = await renderer.render(
      document.useStationery
          ? (await settingsForRole(document.template.printerRole)).stationery.apply(document)
          : document,
      dpi: 150,
      includeRgba: false,
    );
    if (rendered.issues.isNotEmpty) {
      throw StateError('The report could not fit its PDF pages.');
    }
    return pdfEncoder.encode(rendered);
  }

  Future<PrintDocumentOutcome> print(
    ComposedDocument document, {
    PrinterRole? role,
    PrinterRoleSettings? settingsOverride,
    int startPage = 0,
  }) async {
    final selectedRole = role ?? document.template.printerRole;
    try {
      final settings = settingsOverride ?? await settingsForRole(selectedRole);
      final rendered = await _render(
        document,
        settings,
        includeRaster: settings.method != PrinterSendMethod.serial,
      );
      if (rendered.hasBlockingIssues) {
        return Blocked(rendered.issues);
      }
      if (startPage < 0 || startPage >= rendered.pages.length) {
        return const Unsupported('startPageOutOfRange');
      }
      final selectedDocument = RenderedPrintDocument(
        template: rendered.template,
        dpi: rendered.dpi,
        pages: rendered.pages.skip(startPage),
        issues: rendered.issues,
      );

      if (settings.method == PrinterSendMethod.serial) {
        return _sendSerial(
          selectedDocument,
          settings: settings,
          originalStartPage: startPage,
          role: selectedRole,
        );
      }

      final pdfBytes = await pdfEncoder.encode(selectedDocument);
      if (settings.method == PrinterSendMethod.systemPrinter &&
          settings.systemPrinterName != null &&
          settings.systemPrinterName!.isNotEmpty) {
        if (!await systemTransport.supportsDirectPrint) {
          return const Unsupported('systemPrinterUnavailable');
        }
        final printers = await systemTransport.listPrinters();
        if (!printers.contains(settings.systemPrinterName)) {
          return Unsupported('systemPrinterNotFound');
        }
        final sent = await systemTransport.directPrint(
          pdfBytes,
          printerName: settings.systemPrinterName!,
          name: document.template.name,
        );
        return sent
            ? const Sent()
            : Failed(
                PrintFailureKind.unknown,
                StateError('The direct print request was not accepted.'),
                failedPageIndex: startPage,
              );
      }

      if (!await systemTransport.supportsSystemDialog) {
        return const Unsupported('systemPrintUnavailable');
      }
      final opened = await systemTransport.openDialog(
        pdfBytes,
        name: document.template.name,
      );
      return opened ? const DialogOpened() : const Cancelled();
    } on Object catch (error) {
      final kind = error is PrintTransportException
          ? error.kind
          : PrintFailureKind.unknown;
      return Failed(kind, error, failedPageIndex: startPage);
    }
  }

  Future<RenderedPrintDocument> _render(
    ComposedDocument document,
    PrinterRoleSettings settings, {
    required bool includeRaster,
  }) async {
    final rendered = await renderer.render(
      settings.stationery.apply(document),
      dpi: settings.dpi,
      includeRaster: includeRaster,
    );
    if (settings.method != PrinterSendMethod.serial) return rendered;
    final headWidth =
        settings.printableWidthDots ??
        PrinterRoleSettings.defaultPrintableWidthDots;
    final pageWidth = rendered.pages.fold<int>(
      0,
      (width, page) => page.widthPx > width ? page.widthPx : width,
    );
    if (pageWidth <= headWidth) return rendered;
    return RenderedPrintDocument(
      template: rendered.template,
      dpi: rendered.dpi,
      pages: rendered.pages,
      issues: [
        ...rendered.issues,
        PrintLayoutIssue(
          sourceRecordIndex: -1,
          recordIndex: -1,
          elementIndex: -1,
          reason: PrintLayoutIssueReason.printerHeadTooNarrow,
          blocking: true,
          pageWidthDots: pageWidth,
          headWidthDots: headWidth,
        ),
      ],
    );
  }

  Future<PrinterRoleSettings> settingsForRole(PrinterRole role) async {
    final saved = await settingsStore.read(role);
    if (saved != null) return saved;
    if (role == PrinterRole.receipt &&
        serialTransport.isPlatformSupported &&
        serialTransport.configuredPortName != null) {
      return PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        portName: serialTransport.configuredPortName,
        baudRate:
            serialTransport.configuredBaudRate ??
            PrinterRoleSettings.defaultBaudRate,
      );
    }
    return const PrinterRoleSettings();
  }

  Future<PrintDocumentOutcome> _sendSerial(
    RenderedPrintDocument document, {
    required PrinterRoleSettings settings,
    required int originalStartPage,
    required PrinterRole role,
  }) async {
    final configuredPort = settings.portName;
    final configuredBaud = settings.baudRate;

    final webSerial = webSerialTransport;
    if (!serialTransport.isPlatformSupported &&
        webSerial != null &&
        webSerial.isAvailable) {
      for (var index = 0; index < document.pages.length; index++) {
        try {
          final onePage = _singlePage(document, index);
          final bytes = escPosEncoder.encode(onePage, settings: settings);
          final payload = BytesPrintPayload(bytes);
          final result = webSerial is WebSerialPrintTransport
              ? await webSerial.sendConfigured(
                  payload,
                  baudRate: configuredBaud,
                  role: role,
                  usbVendorId: settings.usbVendorId,
                  usbProductId: settings.usbProductId,
                )
              : await webSerial.send(payload);
          final outcome = _mapTransportResult(
            result,
            failedPageIndex: originalStartPage + index,
          );
          if (outcome != null) return outcome;
        } on Object catch (error) {
          return _failedAt(error, originalStartPage + index);
        }
      }
      return const Sent();
    }

    if (!serialTransport.isPlatformSupported ||
        configuredPort == null ||
        configuredPort.trim().isEmpty) {
      return const Unsupported('serialPortNotConfigured');
    }

    for (var index = 0; index < document.pages.length; index++) {
      try {
        final onePage = _singlePage(document, index);
        final bytes = escPosEncoder.encode(onePage, settings: settings);
        final result = await serialTransport.sendConfigured(
          BytesPrintPayload(bytes),
          portName: configuredPort,
          baudRate: configuredBaud,
        );
        final outcome = _mapTransportResult(
          result,
          failedPageIndex: originalStartPage + index,
        );
        if (outcome != null) return outcome;
      } on Object catch (error) {
        return _failedAt(error, originalStartPage + index);
      }
    }
    return const Sent();
  }

  RenderedPrintDocument _singlePage(
    RenderedPrintDocument document,
    int index,
  ) => RenderedPrintDocument(
    template: document.template,
    dpi: document.dpi,
    pages: [document.pages[index]],
    issues: document.issues,
  );

  Failed _failedAt(Object error, int pageIndex) {
    final kind = error is PrintTransportException
        ? error.kind
        : PrintFailureKind.unknown;
    return Failed(kind, error, failedPageIndex: pageIndex);
  }

  PrintDocumentOutcome? _mapTransportResult(
    PrintResult result, {
    required int failedPageIndex,
  }) {
    if (result is PrintDispatched) return null;
    if (result is PrintUnsupported) return Unsupported(result.reason);
    if (result is PrintFailed) {
      final error = result.error;
      final kind = error is PrintTransportException
          ? error.kind
          : PrintFailureKind.unknown;
      return Failed(kind, error, failedPageIndex: failedPageIndex);
    }
    return const Unsupported('unsupportedTransportResult');
  }
}

PrintTemplateKeys printOutcomeMessage(PrintDocumentOutcome outcome) =>
    switch (outcome) {
      Sent() => PrintTemplateKeys.sent,
      DialogOpened() => PrintTemplateKeys.dialog,
      Cancelled() => PrintTemplateKeys.cancelled,
      Blocked() => PrintTemplateKeys.blocked,
      Unsupported(reason: 'webSerialPortSelection') =>
        PrintTemplateKeys.choosePort,
      Unsupported() => PrintTemplateKeys.unsupported,
      Failed() => PrintTemplateKeys.failed,
    };
