import '../scan_capabilities.dart';
import '../scan_result.dart';
import '../scan_service.dart';

class KeyboardOnlyScanService implements ScanService {
  const KeyboardOnlyScanService();

  static const _capabilities = ScanCapabilities(
    keyboardWedge: true,
    camera: false,
  );

  @override
  ScanCapabilities get capabilities => _capabilities;

  @override
  Future<ScanResult> scanWithCamera() async => const ScanUnavailable(
    'Camera scanning is not available in this adapter.',
  );
}
