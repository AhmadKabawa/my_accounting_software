import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';
import 'print_test_fakes.dart';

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
          ComposedElement(templateElement: template.elements.single),
        ]),
    ],
    issues: issues,
  );
}

void main() {
  testWidgets('system dialog outcome distinguishes opened and cancelled', (
    tester,
  ) async {
    final store = PrinterSettingsStore(PrintTestStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(method: PrinterSendMethod.systemDialog),
    );
    final system = FakeSystemPrintTransport();
    final service = testPrintService(
      settingsStore: store,
      system: system,
      serial: FakeSerialGateway(),
    );

    final opened = await tester.runAsync(() => service.print(_document()));
    expect(opened, isA<DialogOpened>());
    expect(system.dialogCalls, 1);

    system.dialogResult = false;
    final cancelled = await tester.runAsync(() => service.print(_document()));
    expect(cancelled, isA<Cancelled>());
  });

  testWidgets('composition issues block output before opening the dialog', (
    tester,
  ) async {
    final store = PrinterSettingsStore(PrintTestStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(method: PrinterSendMethod.systemDialog),
    );
    final system = FakeSystemPrintTransport();
    final service = testPrintService(
      settingsStore: store,
      system: system,
      serial: FakeSerialGateway(),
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

    final result = await tester.runAsync(() => service.print(document));
    expect(result, isA<Blocked>());
    expect(system.dialogCalls, 0);
  });

  testWidgets('serial failure reports the original page index', (tester) async {
    final store = PrinterSettingsStore(PrintTestStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        portName: 'COM9',
        baudRate: 19200,
      ),
    );
    final serial = FakeSerialGateway(failAt: 1);
    final service = testPrintService(
      settingsStore: store,
      system: FakeSystemPrintTransport(),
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
    final store = PrinterSettingsStore(PrintTestStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(
        method: PrinterSendMethod.systemPrinter,
        systemPrinterName: 'Office',
      ),
    );
    final system = FakeSystemPrintTransport()..directAvailable = true;
    final service = testPrintService(
      settingsStore: store,
      system: system,
      serial: FakeSerialGateway(),
    );

    final result = await tester.runAsync(() => service.print(_document()));
    expect(result, isA<Sent>());
    expect(system.directCalls, 1);
    expect(system.dialogCalls, 0);
  });
}
