import 'print_capabilities.dart';
import 'print_format.dart';
import 'print_job.dart';
import 'print_result.dart';
import 'printable_document.dart';

abstract interface class PrintService {
  PrintCapabilities get capabilities;

  Future<PrintResult> print(PrintJob job);
}

/// Selects the first document-preferred format supported by the adapter.
PrintFormat? negotiateFormat(
  PrintableDocument document,
  PrintCapabilities capabilities,
) {
  for (final format in document.supportedFormats) {
    if (capabilities.formats.contains(format)) return format;
  }
  return null;
}
