import 'scan_service.dart';
import 'adapters/keyboard_only_scan_service.dart';

abstract final class ScanServiceFactory {
  /// v1 uses keyboard-wedge input. Future Android/Windows selection belongs
  /// here in core/platform/ as a runtime capability decision, not in Features.
  static ScanService create() => const KeyboardOnlyScanService();
}
