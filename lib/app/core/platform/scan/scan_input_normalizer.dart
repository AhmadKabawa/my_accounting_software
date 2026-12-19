/// Pure normalization for scanner input. No Flutter or platform dependency.
abstract final class ScanInputNormalizer {
  static const _directionalAndZeroWidth = <int>{
    0x200B,
    0x200C,
    0x200D,
    0x200E,
    0x200F,
    0x202A,
    0x202B,
    0x202C,
    0x202D,
    0x202E,
    0x2066,
    0x2067,
    0x2068,
    0x2069,
    0xFEFF,
  };

  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (_isControl(rune) || _directionalAndZeroWidth.contains(rune)) {
        continue;
      }
      buffer.writeCharCode(_asciiDigit(rune));
    }

    var value = buffer.toString().trim();
    // AIM symbology identifier: ] + one letter + one digit.
    if (value.length >= 3 &&
        value.codeUnitAt(0) == 0x5D &&
        _isAsciiLetter(value.codeUnitAt(1)) &&
        _isAsciiDigit(value.codeUnitAt(2))) {
      value = value.substring(3);
    }
    return value.trim();
  }

  static bool _isControl(int rune) =>
      rune < 0x20 || (rune >= 0x7F && rune <= 0x9F);

  static bool _isAsciiDigit(int value) => value >= 0x30 && value <= 0x39;

  static bool _isAsciiLetter(int value) =>
      (value >= 0x41 && value <= 0x5A) || (value >= 0x61 && value <= 0x7A);

  static int _asciiDigit(int rune) {
    if (rune >= 0x0660 && rune <= 0x0669) return 0x30 + rune - 0x0660;
    if (rune >= 0x06F0 && rune <= 0x06F9) return 0x30 + rune - 0x06F0;
    return rune;
  }
}
