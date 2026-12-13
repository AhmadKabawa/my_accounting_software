import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import '../../../helpers/localized_app.dart';
import '../../platform/scan/fake_scan_service.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('Enter normalizes, emits keyboard source and clears field', (
    tester,
  ) async {
    final service = FakeScanService();
    final events = <ScanEvent>[];
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppScanInput(scanService: service, onScan: events.add),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), ' ١٢٣\u200E٤ ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(events, hasLength(1));
    expect(events.single.raw, ' ١٢٣\u200E٤ ');
    expect(events.single.value, '1234');
    expect(events.single.source, ScanSourceKind.keyboardWedge);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
    expect(service.cameraCalls, 0);
  });

  testWidgets('camera action is hidden when capability is absent', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppScanInput(
            scanService: FakeScanService(),
            onScan: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Scan with camera'), findsNothing);
  });

  testWidgets('camera event is normalized and forwarded', (tester) async {
    final event = ScanEvent(
      raw: 'camera raw',
      value: ' ۱۲۳ ',
      source: ScanSourceKind.camera,
      at: DateTime.utc(2026),
    );
    final service = FakeScanService(camera: true, result: Scanned(event));
    final events = <ScanEvent>[];
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppScanInput(scanService: service, onScan: events.add),
        ),
      ),
    );

    await tester.tap(find.text('Scan with camera'));
    await tester.pump();

    expect(service.cameraCalls, 1);
    expect(events, hasLength(1));
    expect(events.single.value, '123');
    expect(events.single.source, ScanSourceKind.camera);
    expect(events.single.raw, 'camera raw');
  });

  testWidgets('disabled input does not submit', (tester) async {
    final events = <ScanEvent>[];
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppScanInput(
            scanService: FakeScanService(camera: true),
            enabled: false,
            onScan: events.add,
          ),
        ),
      ),
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    await tester.enterText(find.byType(TextField), '123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(events, isEmpty);
  });

  testWidgets('requests focus when the input is re-enabled', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      buildTestApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                AppScanInput(
                  scanService: FakeScanService(),
                  enabled: false,
                  focusNode: focusNode,
                  onScan: (_) {},
                ),
                TextButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Refresh'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppScanInput(
            scanService: FakeScanService(),
            enabled: true,
            focusNode: focusNode,
            onScan: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
  });

  for (final direction in TextDirection.values) {
    testWidgets('supports $direction layout', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          direction: direction,
          home: Scaffold(
            body: AppScanInput(
              scanService: FakeScanService(camera: true),
              onScan: (_) {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
