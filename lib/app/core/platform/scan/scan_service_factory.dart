import 'scan_service.dart';
import 'adapters/keyboard_only_scan_service.dart';

abstract final class ScanServiceFactory {
  /// v1 uses keyboard-wedge input. Future Android/Windows selection must use
  /// a runtime branch here in core/platform; conditional imports alone do not
  /// choose the active capability, and Features never select adapters.
  static ScanService create() => const KeyboardOnlyScanService();
}
