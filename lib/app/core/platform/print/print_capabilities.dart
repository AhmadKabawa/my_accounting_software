import 'print_format.dart';

final class PrintCapabilities {
  PrintCapabilities({required Set<PrintFormat> formats})
    : formats = Set.unmodifiable(formats);

  final Set<PrintFormat> formats;

  bool get isSupported => formats.isNotEmpty;
}
