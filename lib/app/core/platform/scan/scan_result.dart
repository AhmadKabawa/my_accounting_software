import 'scan_event.dart';

sealed class ScanResult {
  const ScanResult();
}

final class Scanned extends ScanResult {
  const Scanned(this.event);
  final ScanEvent event;
}

final class ScanCancelled extends ScanResult {
  const ScanCancelled();
}

final class ScanUnavailable extends ScanResult {
  const ScanUnavailable(this.reason);
  final String reason;
}

final class ScanPermissionDenied extends ScanResult {
  const ScanPermissionDenied();
}
