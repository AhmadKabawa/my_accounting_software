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
  testWidgets(
    'wide media is blocked during preview and before serial dispatch',
    (tester) async {
      final store = PrinterSettingsStore(PrintTestStorage());
      await store.write(
        PrinterRole.label,
        const PrinterRoleSettings(
          method: PrinterSendMethod.serial,
          portName: 'COM9',
        ),
      );
      final serial = FakeSerialGateway();
      final service = testPrintService(
        settingsStore: store,
        system: FakeSystemPrintTransport(),
        serial: serial,
      );
      final source = _document();
      final wide = ComposedDocument(
        template: source.template.copyWith(widthMm: 70),
        records: source.records,
        issues: source.issues,
      );
      final preview = await tester.runAsync(() => service.preview(wide));
      final issue = preview!.issues.single;
      expect(issue.reason, PrintLayoutIssueReason.printerHeadTooNarrow);
      expect(issue.pageWidthDots, 560);
      expect(issue.headWidthDots, 480);

      final outcome = await tester.runAsync(() => service.print(wide));
      expect(outcome, isA<Blocked>());
      expect(serial.calls, 0);
    },
  );

  testWidgets('ESC/POS feeds after every page before cutting', (tester) async {
    final renderer = PrintTemplateRenderer();
    final rendered = await tester.runAsync(
      () => renderer.render(_document(recordCount: 2), dpi: 203),
    );
    const settings = PrinterRoleSettings(
      mediaType: PrinterMediaType.dieCut,
      feedMm: 3,
      cutAfterPrint: true,
    );
    final bytes = EscPosImageEncoder().encode(rendered!, settings: settings);
    final feed = [
      for (var index = 0; index < bytes.length - 2; index++)
        if (bytes[index] == 0x1B && bytes[index + 1] == 0x4A) bytes[index + 2],
    ];
    expect(feed, [24, 24]);
    expect(bytes.sublist(bytes.length - 6), [0x1B, 0x4A, 24, 0x1D, 0x56, 0]);
  });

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
