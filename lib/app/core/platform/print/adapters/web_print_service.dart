import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../print.dart';

PrintService createPrintService() => WebPrintService();

/// Browser print-dialog adapter. It dispatches HTML to the browser's print UI;
/// it does not claim that a physical printer is connected or available.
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
      final html = _repeatHtmlBody(payload.html, job.copies);
      final blob = web.Blob(
        [html.toJS].toJS,
        web.BlobPropertyBag(type: 'text/html;charset=utf-8'),
      );
      final objectUrl = web.URL.createObjectURL(blob);
      final frame = web.HTMLIFrameElement()
        ..width = '0'
        ..height = '0'
        ..style.visibility = 'hidden'
        ..style.position = 'fixed'
        ..setAttribute('aria-hidden', 'true')
        ..src = objectUrl;

      final completer = Completer<PrintResult>();
      var cleaned = false;
      void cleanup() {
        if (cleaned) return;
        cleaned = true;
        frame.remove();
        web.URL.revokeObjectURL(objectUrl);
      }

      Timer(const Duration(minutes: 2), () {
        cleanup();
        if (!completer.isCompleted) {
          completer.complete(
            PrintFailed(TimeoutException('Browser print frame did not load.')),
          );
        }
      });
      frame.addEventListener(
        'load',
        ((web.Event event) {
          try {
            frame.contentWindow?.print();
            if (!completer.isCompleted) {
              completer.complete(const PrintDispatched());
            }
          } catch (error) {
            cleanup();
            if (!completer.isCompleted) {
              completer.complete(PrintFailed(error));
            }
          }
        }).toJS,
      );
      web.document.body?.append(frame);
      return completer.future;
    } catch (error) {
      return PrintFailed(error);
    }
  }

  String _repeatHtmlBody(String html, int copies) {
    if (copies == 1) return html;
    final bodyOpen = RegExp(r'<body[^>]*>', caseSensitive: false).firstMatch(html);
    final bodyClose = RegExp(r'</body>', caseSensitive: false).firstMatch(html);
    if (bodyOpen == null || bodyClose == null) return html;
    final body = html.substring(bodyOpen.end, bodyClose.start);
    return html.replaceRange(
      bodyClose.start,
      bodyClose.start,
      List<String>.filled(copies - 1, body).join(),
    );
  }
}
