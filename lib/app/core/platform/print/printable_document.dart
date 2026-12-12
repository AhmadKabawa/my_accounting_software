import 'paper_spec.dart';
import 'print_format.dart';
import 'print_payload.dart';

/// A document that can be rendered by one or more print adapters.
abstract interface class PrintableDocument {
  String get title;
  PaperSpec get paper;

  /// Ordered from most to least preferred.
  List<PrintFormat> get supportedFormats;

  PrintPayload render(PrintFormat format);
}
