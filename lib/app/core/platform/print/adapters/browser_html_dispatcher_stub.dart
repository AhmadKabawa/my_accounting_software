import '../print_result.dart';
import '../transport/print_transport_failure.dart';

bool get isAvailable => false;

Future<PrintResult> dispatchHtmlToBrowser(String html) async => PrintFailed(
  const PrintTransportException(PrintFailureKind.disconnected),
);
