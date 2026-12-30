/// Decides whether a camera sighting is a new scan.
///
/// The camera reports the same barcode several times per second. A code counts
/// again only after it has been out of view for [rearm]; a different code
/// counts immediately.
final class ScanGate {
  ScanGate({this.rearm = const Duration(milliseconds: 1200)});

  final Duration rearm;
  final Map<String, DateTime> _lastSeen = {};

  bool accept(String code, DateTime now) {
    final previous = _lastSeen[code];
    _lastSeen[code] = now;
    return previous == null || now.difference(previous) >= rearm;
  }
}
