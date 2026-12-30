import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../live_camera_scan_service.dart';
import '../scan_capabilities.dart';
import '../scan_result.dart';

/// Android, iOS, macOS and Web camera reading through `mobile_scanner`.
class MobileScanService implements LiveCameraScanService {
  const MobileScanService();

  static const _capabilities = ScanCapabilities(
    keyboardWedge: true,
    camera: true,
  );

  @override
  ScanCapabilities get capabilities => _capabilities;

  @override
  Future<ScanResult> scanWithCamera() async =>
      const ScanUnavailable('Use the embedded preview.');

  @override
  Widget buildPreview({
    required ValueChanged<String> onCode,
    required Widget error,
  }) => MobileScanner(
    onDetect: (capture) {
      for (final barcode in capture.barcodes) {
        final value = barcode.rawValue;
        if (value != null && value.isNotEmpty) onCode(value);
      }
    },
    errorBuilder: (_, _) => error,
  );
}
