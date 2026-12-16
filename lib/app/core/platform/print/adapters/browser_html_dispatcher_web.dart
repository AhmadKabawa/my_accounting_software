import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../print_result.dart';

bool get isAvailable => true;

/// Shared browser iframe dispatch used by both legacy and pipeline services.
Future<PrintResult> dispatchHtmlToBrowser(String html) async {
  try {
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
        completer.complete(PrintFailed(
          TimeoutException('Browser print frame did not load.'),
        ));
      }
    });
    frame.onLoad.listen((_) {
      try {
        frame.contentWindow?.print();
        if (!completer.isCompleted) completer.complete(const PrintDispatched());
      } catch (error) {
        cleanup();
        if (!completer.isCompleted) completer.complete(PrintFailed(error));
      }
    });
    web.document.body?.append(frame);
    return completer.future;
  } catch (error) {
    return PrintFailed(error);
  }
}
