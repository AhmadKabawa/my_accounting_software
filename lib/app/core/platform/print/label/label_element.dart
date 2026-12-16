import 'barcode_symbology.dart';

/// Semantic text roles used by device-specific label layouts.
enum LabelTextRole { title, subtitle, code, price, note, body }

/// Direction policy for natural-language text and machine-readable codes.
enum LabelTextDirection { auto, ltr, rtl }

/// A single vertically-flowing label element.
sealed class LabelElement {
  const LabelElement();
}

/// Text content with semantic styling and direction.
final class LabelText extends LabelElement {
  const LabelText({
    required this.text,
    this.role = LabelTextRole.body,
    this.direction = LabelTextDirection.auto,
    this.bold = false,
  });

  final String text;
  final LabelTextRole role;
  final LabelTextDirection direction;
  final bool bold;
}

/// A linear barcode and its optional human-readable value.
final class LabelBarcode extends LabelElement {
  const LabelBarcode({
    required this.value,
    required this.symbology,
    this.showValue = true,
  });

  final String value;
  final BarcodeSymbology symbology;
  final bool showValue;
}
