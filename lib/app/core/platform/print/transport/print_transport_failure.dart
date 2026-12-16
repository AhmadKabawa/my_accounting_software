/// Normalized failure categories shared by transports and the print use case.
enum PrintFailureKind { portBusy, disconnected, paperOut, timeout, unknown }

/// A transport error with a stable category for feature-level translation.
final class PrintTransportException implements Exception {
  const PrintTransportException(this.kind, [this.cause]);

  final PrintFailureKind kind;
  final Object? cause;

  @override
  String toString() => cause?.toString() ?? kind.name;
}
