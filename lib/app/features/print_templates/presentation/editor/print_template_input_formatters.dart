import 'package:flutter/services.dart';

/// Whole-value formatters for physical template measurements and ratios.
abstract final class PrintTemplateInputFormatters {
  static final integer = TextInputFormatter.withFunction(
    (oldValue, newValue) =>
        RegExp(r'^\d+$').hasMatch(newValue.text) ? newValue : oldValue,
  );

  static final decimal = TextInputFormatter.withFunction(
    (oldValue, newValue) =>
        RegExp(r'^\d+(?:\.\d*)?$').hasMatch(newValue.text)
            ? newValue
            : oldValue,
  );

  static final optionalDecimal = TextInputFormatter.withFunction(
    (oldValue, newValue) =>
        (newValue.text.isEmpty ||
            RegExp(r'^\d+(?:\.\d*)?$').hasMatch(newValue.text))
        ? newValue
        : oldValue,
  );
}
