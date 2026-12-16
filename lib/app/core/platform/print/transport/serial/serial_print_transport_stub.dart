import '../../print_payload.dart';
import '../../print_result.dart';

bool get isAvailable => false;

Future<PrintResult> send(PrintPayload payload) async =>
    const PrintUnsupported('Serial printing is unavailable on this platform.');
