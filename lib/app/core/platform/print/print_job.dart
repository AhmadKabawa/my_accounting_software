import 'printable_document.dart';

/// A request to dispatch a document to the platform print destination.
final class PrintJob {
  PrintJob({required this.document, this.copies = 1})
    : assert(copies >= 1, 'copies must be at least one');

  final PrintableDocument document;
  final int copies;
}
