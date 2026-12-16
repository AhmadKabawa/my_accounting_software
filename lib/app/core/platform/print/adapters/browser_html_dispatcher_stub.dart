import '../print_result.dart';

bool get isAvailable => false;

Future<PrintResult> dispatchHtmlToBrowser(String html) async =>
    PrintFailed(UnsupportedError(''));
