import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/platform/scan/adapters/keyboard_only_scan_service.dart';

void main() {
  test('keyboard-only adapter advertises keyboard and no camera', () {
    const service = KeyboardOnlyScanService();
    expect(service.capabilities.keyboardWedge, isTrue);
    expect(service.capabilities.camera, isFalse);
  });

  test('camera request is explicitly unavailable', () async {
    const service = KeyboardOnlyScanService();
    expect(await service.scanWithCamera(), isA<ScanUnavailable>());
  });
}
