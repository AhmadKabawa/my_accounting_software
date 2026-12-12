import 'printable_document.dart';

/// A request to dispatch a document to the platform print destination.
final class PrintJob {
  PrintJob({required this.document, this.copies = 1}) {
    if (copies < 1) {
      throw ArgumentError.value(copies, 'copies', 'Must be at least one.');
    }
  }

  final PrintableDocument document;
  final int copies;
}
