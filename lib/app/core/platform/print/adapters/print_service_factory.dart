import '../print.dart';
import 'unsupported_print_service.dart'
    if (dart.library.js_interop) 'web_print_service.dart' as implementation;

/// Android and Windows adapters can be selected here when implemented.
PrintService createPrintService() => implementation.createPrintService();
