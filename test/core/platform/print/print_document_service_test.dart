import 'dart:typed_data';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

final class _MemoryStorage implements StorageService {
  final Map<String, Object?> values = {};

  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key.toStringKey()] = value;
  }

  @override
  Future<T?> read<T>(StorageKey key) async =>
      values[key.toStringKey()] as T?;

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

final class _FakeSystemPrintTransport implements SystemPrintTransport {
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
  Future<bool> openDialog(
    Uint8List pdfBytes, {
    required String name,
  }) async {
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

final class _FakeSerialGateway implements SerialPrintGateway {
  _FakeSerialGateway({this.failAt});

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

PrintTemplate _template() => PrintTemplate(
  id: 'test.service',
  name: 'Service test',
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  elements: const [PrintStaticTextElement('Label')],
);

ComposedDocument _document({
  int recordCount = 1,
  List<PrintCompositionIssue> issues = const [],
}) {
  final template = _template();
  return ComposedDocument(
    template: template,
    records: [
      for (var index = 0; index < recordCount; index++)
        ComposedRecord([
          ComposedElement(
            templateElement: template.elements.single,
          ),
        ]),
    ],
    issues: issues,
  );
}

PrintDocumentService _service({
  required PrinterSettingsStore settingsStore,
  required _FakeSystemPrintTransport system,
  required _FakeSerialGateway serial,
}) => PrintDocumentService(
  renderer: PrintTemplateRenderer(),
  pdfEncoder: PdfPrintDocumentEncoder(),
  escPosEncoder: EscPosImageEncoder(),
  settingsStore: settingsStore,
  serialTransport: serial,
  systemTransport: system,
);

void main() {
  testWidgets('system dialog outcome distinguishes opened and cancelled', (
    tester,
  ) async {
    final store = PrinterSettingsStore(_MemoryStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(method: PrinterSendMethod.systemDialog),
    );
    final system = _FakeSystemPrintTransport();
    final service = _service(
      settingsStore: store,
      system: system,
      serial: _FakeSerialGateway(),
    );

    final opened = await tester.runAsync(
      () => service.print(_document()),
    );
    expect(opened, isA<DialogOpened>());
    expect(system.dialogCalls, 1);

    system.dialogResult = false;
    final cancelled = await tester.runAsync(
      () => service.print(_document()),
    );
    expect(cancelled, isA<Cancelled>());
  });

  testWidgets('composition issues block output before opening the dialog', (
    tester,
  ) async {
    final store = PrinterSettingsStore(_MemoryStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(method: PrinterSendMethod.systemDialog),
    );
    final system = _FakeSystemPrintTransport();
    final service = _service(
      settingsStore: store,
      system: system,
      serial: _FakeSerialGateway(),
    );
    final document = _document(
      issues: const [
        PrintCompositionIssue(
          recordIndex: 0,
          elementIndex: 0,
          reason: PrintCompositionIssueReason.missingBarcode,
        ),
      ],
    );

    final result = await tester.runAsync(
      () => service.print(document),
    );
    expect(result, isA<Blocked>());
    expect(system.dialogCalls, 0);
  });

  testWidgets('serial failure reports the original page index', (
    tester,
  ) async {
    final store = PrinterSettingsStore(_MemoryStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        portName: 'COM9',
        baudRate: 19200,
      ),
    );
    final serial = _FakeSerialGateway(failAt: 1);
    final service = _service(
      settingsStore: store,
      system: _FakeSystemPrintTransport(),
      serial: serial,
    );

    final result = await tester.runAsync(
      () => service.print(_document(recordCount: 2)),
    );
    expect(result, isA<Failed>());
    expect((result as Failed).failedPageIndex, 1);
    expect(serial.calls, 2);
  });
  testWidgets('direct printing requires the explicit platform capability', (
    tester,
  ) async {
    final store = PrinterSettingsStore(_MemoryStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(
        method: PrinterSendMethod.systemPrinter,
        systemPrinterName: 'Office',
      ),
    );
    final system = _FakeSystemPrintTransport()..directAvailable = true;
    final service = _service(
      settingsStore: store,
      system: system,
      serial: _FakeSerialGateway(),
    );

    final result = await tester.runAsync(
      () => service.print(_document()),
    );
    expect(result, isA<Sent>());
    expect(system.directCalls, 1);
    expect(system.dialogCalls, 0);
  });

}
