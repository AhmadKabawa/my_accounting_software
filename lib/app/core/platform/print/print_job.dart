import 'printable_document.dart';

/// A request to dispatch a document to the platform print destination.
///
/// The system print dialog is the destination for v1. Add an explicit target
/// contract only when a concrete adapter needs user-selectable destinations.
final class PrintJob {
  PrintJob({required this.document, this.copies = 1}) {
    if (copies < 1) {
      throw ArgumentError.value(copies, 'copies', 'Must be at least one.');
    }
  }

  final PrintableDocument document;
  final int copies;
}
