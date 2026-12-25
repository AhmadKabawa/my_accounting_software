import 'package:flutter/services.dart';

/// Accepts decimal quotes from Latin, Arabic, and Persian keyboards and shows
/// thousands separators while typing. `.` (or `٫`) is the decimal separator.
///
/// The controller text is grouped: pass it through [ungroup] before parsing.
class FxRateInputFormatter extends TextInputFormatter {
  const FxRateInputFormatter();

  static final _localDigits = RegExp('[٠-٩۰-۹٫]');
  static final _separators = RegExp('[,٬]');
  static final _decimal = RegExp(r'^\d*\.?\d*$');
  static final _groupPoint = RegExp(r'\B(?=(\d{3})+(?!\d))');
  static const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  static const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

  static String ungroup(String text) => text.replaceAll(_separators, '');

  /// Groups the integer part only; fraction digits stay exactly as given.
  static String group(String text) {
    final raw = ungroup(text);
    final dot = raw.indexOf('.');
    final integer = dot < 0 ? raw : raw.substring(0, dot);
    final grouped = integer.replaceAll(_groupPoint, ',');
    return dot < 0 ? grouped : '$grouped${raw.substring(dot)}';
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;

    final latin = newValue.text.replaceAllMapped(_localDigits, (match) {
      final character = match[0]!;
      if (character == '٫') return '.';
      final arabic = _arabicDigits.indexOf(character);
      return (arabic >= 0 ? arabic : _persianDigits.indexOf(character))
          .toString();
    });
    final raw = ungroup(latin);
    if (!_decimal.hasMatch(raw)) return oldValue;

    final text = group(raw);
    int moved(int offset) {
      if (offset < 0) return offset;
      var remaining = ungroup(latin.substring(0, offset)).length;
      var position = 0;
      while (position < text.length && remaining > 0) {
        if (text[position] != ',') remaining--;
        position++;
      }
      return position;
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection(
        baseOffset: moved(newValue.selection.baseOffset),
        extentOffset: moved(newValue.selection.extentOffset),
      ),
    );
  }
}
