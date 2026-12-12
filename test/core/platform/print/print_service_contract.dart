import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

/// Reusable contract checks for every PrintService implementation.
void definePrintServiceContract({
  required String name,
  required PrintService Function() createService,
  required PrintableDocument document,
}) {
  group('$name print service contract', () {
    test('exposes immutable format capabilities', () {
      final service = createService();
      expect(
        () => service.capabilities.formats.add(PrintFormat.html),
        throwsUnsupportedError,
      );
    });

    test('accepts a valid print job and returns a typed result', () async {
      final service = createService();
      final result = await service.print(PrintJob(document: document));
      expect(result, isA<PrintResult>());
    });
  });
}
