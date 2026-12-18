import 'dart:typed_data';

import 'package:printing/printing.dart';

/// Testable contract for system dialogs and capability-gated direct printing.
abstract interface class SystemPrintTransport {
  Future<bool> get supportsSystemDialog;
  Future<bool> get supportsDirectPrint;
  Future<List<String>> listPrinters();

  Future<bool> openDialog(
    Uint8List pdfBytes, {
    required String name,
  });

  Future<bool> directPrint(
    Uint8List pdfBytes, {
    required String printerName,
    required String name,
  });
}

/// Adapter over the cross-platform printing plugin.
final class PrintingSystemPrintTransport implements SystemPrintTransport {
  const PrintingSystemPrintTransport();

  @override
  Future<bool> get supportsSystemDialog async =>
      (await Printing.info()).canPrint;

  @override
  Future<bool> get supportsDirectPrint async =>
      (await Printing.info()).directPrint;

  @override
  Future<List<String>> listPrinters() async {
    final info = await Printing.info();
    if (!info.canListPrinters) return const [];
    final printers = await Printing.listPrinters();
    return List<String>.unmodifiable(
      printers.map((printer) => printer.name),
    );
  }

  @override
  Future<bool> openDialog(
    Uint8List pdfBytes, {
    required String name,
  }) async {
    if (!await supportsSystemDialog) return false;
    return Printing.layoutPdf(
      name: name,
      dynamicLayout: false,
      onLayout: (_) async => pdfBytes,
    );
  }

  @override
  Future<bool> directPrint(
    Uint8List pdfBytes, {
    required String printerName,
    required String name,
  }) async {
    final info = await Printing.info();
    if (!info.directPrint || !info.canListPrinters) return false;

    final printers = await Printing.listPrinters();
    Printer? selected;
    for (final printer in printers) {
      if (printer.name == printerName) {
        selected = printer;
        break;
      }
    }
    if (selected == null) return false;

    return Printing.directPrintPdf(
      printer: selected,
      name: name,
      dynamicLayout: false,
      onLayout: (_) async => pdfBytes,
    );
  }
}
