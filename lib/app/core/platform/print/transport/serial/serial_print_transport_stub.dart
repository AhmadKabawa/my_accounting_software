import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport_failure.dart';

String? get configuredPortName => null;
int? get configuredBaudRate => null;
bool get isAvailable => false;
List<String> get availablePorts => const [];

Future<PrintResult> send(
  PrintPayload payload, {
  String? portName,
  int? baudRate,
}) async => PrintFailed(
  const PrintTransportException(PrintFailureKind.disconnected),
);
