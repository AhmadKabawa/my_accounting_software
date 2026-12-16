import '../print.dart';
import '../html_copies.dart';
import 'browser_html_dispatcher.dart';

PrintService createPrintService() => WebPrintService();

/// Legacy browser adapter retained while feature migrations are in progress.
final class WebPrintService implements PrintService {
  @override
  PrintCapabilities get capabilities =>
      PrintCapabilities(formats: const {PrintFormat.html});

  @override
  Future<PrintResult> print(PrintJob job) async {
    final format = negotiateFormat(job.document, capabilities);
    if (format == null) {
      return const PrintUnsupported(
        'The document has no format supported by the browser adapter.',
      );
    }
    try {
      final payload = job.document.render(format);
      if (payload is! HtmlPrintPayload) {
        return const PrintUnsupported(
          'The selected format did not produce HTML content.',
        );
      }
      return dispatchHtmlToBrowser(repeatHtmlBody(payload.html, job.copies));
    } catch (error) {
      return PrintFailed(error);
    }
  }
}
