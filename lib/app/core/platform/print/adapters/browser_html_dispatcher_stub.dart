import '../print_result.dart';

bool get isAvailable => false;

Future<PrintResult> dispatchHtmlToBrowser(String html) async =>
    const PrintUnsupported('Browser printing is unavailable on this platform.');
