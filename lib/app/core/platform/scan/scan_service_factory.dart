import 'package:flutter/foundation.dart';

import 'scan_service.dart';
import 'adapters/keyboard_only_scan_service.dart';
import 'adapters/mobile_scan_service.dart';

abstract final class ScanServiceFactory {
  /// USB/Bluetooth keyboard-wedge scanners work everywhere. The camera is
  /// added where `mobile_scanner` is supported; Windows and Linux are not.
  static ScanService create() {
    final camera =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    return camera ? const MobileScanService() : const KeyboardOnlyScanService();
  }
}
