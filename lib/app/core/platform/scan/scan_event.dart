enum ScanSourceKind { keyboardWedge, camera }

class ScanEvent {
  const ScanEvent({
    required this.raw,
    required this.value,
    required this.source,
    required this.at,
  });

  /// Exact scanner payload before normalization.
  final String raw;

  /// Safe, normalized value for lookup and assignment.
  final String value;
  final ScanSourceKind source;
  final DateTime at;
}
