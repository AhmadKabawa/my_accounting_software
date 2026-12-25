import 'package:flutter/services.dart';

/// Accepts decimal quotes from Latin, Arabic, and Persian keyboards.
class FxRateInputFormatter extends TextInputFormatter {
  const FxRateInputFormatter();

  static final _localDigits = RegExp('[٠-٩۰-۹٫]');
  static final _decimal = RegExp(r'^\d*\.?\d*$');
  static const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  static const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;

    final text = newValue.text.replaceAllMapped(_localDigits, (match) {
      final character = match[0]!;
      if (character == '٫') return '.';
      final arabic = _arabicDigits.indexOf(character);
      return (arabic >= 0 ? arabic : _persianDigits.indexOf(character))
          .toString();
    });
    return _decimal.hasMatch(text) ? newValue.copyWith(text: text) : oldValue;
  }
}
