sealed class PrintResult {
  const PrintResult();
}

final class PrintDispatched extends PrintResult {
  const PrintDispatched();
}

final class PrintUnsupported extends PrintResult {
  const PrintUnsupported(this.reason);

  final String reason;
}

final class PrintFailed extends PrintResult {
  const PrintFailed(this.error);

  final Object error;
}
