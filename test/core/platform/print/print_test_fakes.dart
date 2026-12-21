import 'dart:typed_data';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

final class PrintTestStorage implements StorageService {
  final Map<String, Object?> values = {};

  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key.toStringKey()] = value;
  }

  @override
  Future<T?> read<T>(StorageKey key) async => values[key.toStringKey()] as T?;

  @override
  Future<void> delete(StorageKey key) async {
    values.remove(key.toStringKey());
  }

  @override
  Future<void> clearAll() async {
    values.clear();
  }

  @override
  Future<bool> containsKey(StorageKey key) async =>
      values.containsKey(key.toStringKey());
}

final class FakeSystemPrintTransport implements SystemPrintTransport {
  bool directAvailable = false;
  bool dialogResult = true;
  bool directResult = true;
  List<String> printers = const ['Office'];
  int dialogCalls = 0;
  int directCalls = 0;

  @override
  Future<bool> get supportsSystemDialog async => true;

  @override
  Future<bool> get supportsDirectPrint async => directAvailable;

  @override
  Future<List<String>> listPrinters() async => printers;

  @override
  Future<bool> openDialog(Uint8List pdfBytes, {required String name}) async {
    dialogCalls++;
    return dialogResult;
  }

  @override
  Future<bool> directPrint(
    List<int> pdfBytes, {
    required String printerName,
    required String name,
  }) async {
    directCalls++;
    return directResult;
  }
}

final class FakeSerialGateway implements SerialPrintGateway {
  FakeSerialGateway({this.failAt});

  final int? failAt;
  int calls = 0;

  @override
  bool get isAvailable => false;

  @override
  bool get isPlatformSupported => true;

  @override
  String? get configuredPortName => null;

  @override
  int? get configuredBaudRate => null;

  @override
  Future<List<String>> listPorts() async => const [];

  @override
  Future<PrintResult> sendConfigured(
    PrintPayload payload, {
    required String portName,
    required int baudRate,
  }) async {
    final current = calls++;
    if (current == failAt) {
      return PrintFailed(StateError('simulated serial failure'));
    }
    return const PrintDispatched();
  }
}

PrintDocumentService testPrintService({
  required PrinterSettingsStore settingsStore,
  required FakeSystemPrintTransport system,
  required FakeSerialGateway serial,
}) => PrintDocumentService(
  renderer: PrintTemplateRenderer(),
  pdfEncoder: PdfPrintDocumentEncoder(),
  escPosEncoder: EscPosImageEncoder(),
  settingsStore: settingsStore,
  serialTransport: serial,
  systemTransport: system,
);
