import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport_failure.dart';

bool get isAvailable => false;

Future<PrintResult> send(PrintPayload payload, {int? baudRate}) async =>
    PrintFailed(const PrintTransportException(PrintFailureKind.disconnected));
