import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/platform/scan/adapters/keyboard_only_scan_service.dart';

void main() {
  group('ScanService adapter contract', () {
    test('capabilities are stable and camera result is explicit', () async {
      const ScanService service = KeyboardOnlyScanService();
      expect(service.capabilities.keyboardWedge, isTrue);
      final result = await service.scanWithCamera();
      expect(result, isA<ScanUnavailable>());
    });
  });
}
