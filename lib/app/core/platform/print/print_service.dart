import 'print_capabilities.dart';
import 'print_format.dart';
import 'print_job.dart';
import 'print_result.dart';

abstract interface class PrintService {
  PrintCapabilities get capabilities;

  Future<PrintResult> print(PrintJob job);
}

/// Selects the first document-preferred format supported by the adapter.
PrintFormat? negotiateFormat(
  List<PrintFormat> preferred,
  PrintCapabilities capabilities,
) {
  for (final format in preferred) {
    if (capabilities.formats.contains(format)) return format;
  }
  return null;
}
