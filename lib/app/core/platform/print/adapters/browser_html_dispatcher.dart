import '../print_result.dart';
import 'browser_html_dispatcher_stub.dart'
    if (dart.library.js_interop) 'browser_html_dispatcher_web.dart'
    as platform;

/// Whether this build can open the browser print dialog.
bool get browserHtmlPrintAvailable => platform.isAvailable;

/// Sends HTML to the browser's hidden print frame.
Future<PrintResult> dispatchHtmlToBrowser(String html) =>
    platform.dispatchHtmlToBrowser(html);
