/// Pure barcode helpers (no Flutter): symbology detection and GS1 check digit.
///
/// Factory barcodes are entered as plain values; the symbology is detected from
/// the value so the user does not have to choose it (CAT-02 barcode decision).
abstract final class BarcodeFormat {
  static const ean13 = 'EAN13';
  static const ean8 = 'EAN8';
  static const upc = 'UPC';
  static const code128 = 'CODE128';

  static const _ean13Length = 13;
  static const _upcLength = 12;
  static const _ean8Length = 8;
  static const _checkedLengths = {_ean13Length, _upcLength, _ean8Length};
  static const _tripleWeight = 3;
  static const _modulo = 10;

  static final _digits = RegExp(r'^\d+$');
  static final _zero = '0'.codeUnitAt(0);

  /// 13 digits = EAN13, 12 = UPC, 8 = EAN8, anything else = CODE128.
  static String detectType(String value) {
    final text = value.trim();
    if (_digits.hasMatch(text)) {
      switch (text.length) {
        case _ean13Length:
          return ean13;
        case _upcLength:
          return upc;
        case _ean8Length:
          return ean8;
      }
    }
    return code128;
  }

  /// False only for an 8/12/13-digit value whose GS1 check digit is wrong.
  /// Any other value has no check digit to verify and passes.
  static bool hasValidCheckDigit(String value) {
    final text = value.trim();
    if (!_digits.hasMatch(text) || !_checkedLengths.contains(text.length)) {
      return true;
    }
    var sum = 0;
    for (var i = 0; i < text.length - 1; i++) {
      final digit = text.codeUnitAt(text.length - 2 - i) - _zero;
      sum += i.isEven ? digit * _tripleWeight : digit;
    }
    final expected = (_modulo - sum % _modulo) % _modulo;
    return expected == text.codeUnitAt(text.length - 1) - _zero;
  }
}
