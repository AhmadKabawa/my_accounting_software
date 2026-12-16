import 'package:equatable/equatable.dart';

import 'barcode_symbology.dart';

/// Semantic text roles used by device-specific label layouts.
enum LabelTextRole { title, subtitle, code, price, note, body }

/// Direction policy for natural-language text and machine-readable codes.
enum LabelTextDirection { auto, ltr, rtl }

/// A single vertically-flowing label element.
sealed class LabelElement extends Equatable {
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

  @override
  List<Object?> get props => [text, role, direction, bold];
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

  @override
  List<Object?> get props => [value, symbology, showValue];
}
