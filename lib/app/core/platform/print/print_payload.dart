import 'print_format.dart';

/// Platform-neutral content produced by a [PrintableDocument].
sealed class PrintPayload {
  const PrintPayload();
}

/// HTML content consumed by the HTML print adapter.
final class HtmlPrintPayload extends PrintPayload {
  const HtmlPrintPayload(this.html);

  final String html;
}
