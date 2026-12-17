import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport_failure.dart';

String? get configuredPortName => null;
int? get configuredBaudRate => null;
bool get isAvailable => false;

Future<PrintResult> send(PrintPayload payload) async => PrintFailed(
  const PrintTransportException(PrintFailureKind.disconnected),
);