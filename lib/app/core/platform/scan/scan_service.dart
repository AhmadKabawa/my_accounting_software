import 'scan_capabilities.dart';
import 'scan_result.dart';

/// Platform-independent scan port.
///
/// A future camera adapter owns its camera UI, lifecycle and permission
/// request, and returns a [ScanResult]. No BuildContext crosses this boundary.
abstract interface class ScanService {
  ScanCapabilities get capabilities;

  Future<ScanResult> scanWithCamera();
}
