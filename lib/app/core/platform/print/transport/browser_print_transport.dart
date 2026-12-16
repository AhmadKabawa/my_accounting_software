import '../adapters/browser_html_dispatcher.dart';
import '../device/printer_profile.dart';
import '../print_payload.dart';
import '../print_result.dart';
import 'print_transport.dart';

/// Browser print-dialog transport for HTML payloads.
final class BrowserPrintTransport implements PrintTransport {
  const BrowserPrintTransport();

  @override
  PrinterTransportKind get kind => PrinterTransportKind.browser;

  @override
  bool get isAvailable => browserHtmlPrintAvailable;

  @override
  Future<PrintResult> send(PrintPayload payload) {
    if (payload is! HtmlPrintPayload) {
      return Future.value(PrintFailed(
        ArgumentError('Browser transport requires an HTML payload.'),
      ));
    }
    return dispatchHtmlToBrowser(payload.html);
  }
}
