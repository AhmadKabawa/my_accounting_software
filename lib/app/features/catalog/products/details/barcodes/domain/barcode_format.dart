/// Pure barcode helpers: symbology detection, normalization and GS1 checks.
abstract final class BarcodeFormat {
  static const ean13 = 'EAN13';
  static const ean8 = 'EAN8';
  static const upc = 'UPC';
  static const upce = 'UPCE';
  static const itf14 = 'ITF14';
  static const code128 = 'CODE128';
  static const code39 = 'CODE39';
  static const supportedTypes = <String>[
    ean13,
    ean8,
    upc,
    upce,
    code128,
    code39,
    itf14,
  ];

  static final _digits = RegExp(r'^\d+$');
  static final _code39 = RegExp(r'^[0-9A-Z\-.$/+% ]+$');
  static final _code128 = RegExp(r'^[\x21-\x7E]{1,100}

  /// Removes HID reader terminators and trims surrounding whitespace.
  static String normalize(String value) =>
      value.replaceAll(RegExp(r'[\r\n\t]'), '').trim();

  /// Suggests a GTIN symbology by fixed length. Check-digit validity is
  /// evaluated separately so an invalid GTIN is not silently treated as CODE128.
  /// UPC-E remains an explicit override because its eight digits are ambiguous.
  static String detectType(String value) {
    final text = normalize(value);
    if (_digits.hasMatch(text)) {
      if (text.length == 14) return itf14;
      if (text.length == 13) return ean13;
      if (text.length == 12) return upc;
      if (text.length == 8) {
        return text.startsWith('0') || text.startsWith('1') ? upce : ean8;
      }
    }
    if (text.isNotEmpty &&
        text.length <= 100 &&
        _code39.hasMatch(text) &&
        RegExp(r'[A-Z]').hasMatch(text)) {
      return code39;
    }
    return code128;
  }

  /// Validates the selected symbology and rejects malformed fixed-length GTINs.
  static bool hasValidCheckDigit(String value, {String? barcodeType}) {
    final text = normalize(value);
    if (text.isEmpty) return false;
    final type = barcodeType ?? detectType(text);
    if (type == code128) return _code128.hasMatch(text);
    if (type == code39) {
      return text.length <= 100 && _code39.hasMatch(text);
    }
    if (!_digits.hasMatch(text)) return false;

    switch (type) {
      case ean13:
        return text.length == 13 && _hasGtinCheckDigit(text);
      case upc:
        return text.length == 12 && _hasGtinCheckDigit(text);
      case ean8:
        return text.length == 8 && _hasGtinCheckDigit(text);
      case itf14:
        return text.length == 14 && _hasGtinCheckDigit(text);
      case upce:
        return _isValidUpce(text);
      default:
        return false;
    }
  }

  static bool _hasGtinCheckDigit(String value) {
    if (value.length < 2) return false;
    var sum = 0;
    for (var i = 0; i < value.length - 1; i++) {
      final digit = int.parse(value[value.length - 2 - i]);
      sum += i.isEven ? digit * 3 : digit;
    }
    final expected = (10 - sum % 10) % 10;
    return expected == int.parse(value[value.length - 1]);
  }

  static bool _isValidUpce(String value) {
    if (value.length != 8 || !_digits.hasMatch(value)) return false;
    final numberSystem = value[0];
    if (numberSystem != '0' && numberSystem != '1') return false;

    final compressed = value.substring(1, 7);
    final checkDigit = value[7];
    final d2 = compressed[0];
    final d3 = compressed[1];
    final d4 = compressed[2];
    final d5 = compressed[3];
    final d6 = compressed[4];
    final d7 = compressed[5];

    final String upcBody = switch (d7) {
      '0' || '1' || '2' =>
        '$numberSystem$d2$d3$d7' + '0000' + '$d4$d5$d6',
      '3' => '$numberSystem$d2$d3$d4' + '00000' + '$d5$d6',
      '4' => '$numberSystem$d2$d3$d4$d5' + '00000' + '$d6',
      _ => '$numberSystem$d2$d3$d4$d5$d6' + '0000' + '$d7',
    };
    return _hasGtinCheckDigit('$upcBody$checkDigit');
  }
}
);

  /// Removes HID reader terminators and trims surrounding whitespace.
  static String normalize(String value) =>
      value.replaceAll(RegExp(r'[\r\n\t]'), '').trim();

  /// Suggests a GTIN symbology by fixed length. Check-digit validity is
  /// evaluated separately so an invalid GTIN is not silently treated as CODE128.
  /// UPC-E remains an explicit override because its eight digits are ambiguous.
  static String detectType(String value) {
    final text = normalize(value);
    if (_digits.hasMatch(text)) {
      if (text.length == 14) return itf14;
      if (text.length == 13) return ean13;
      if (text.length == 12) return upc;
      if (text.length == 8) {
        return text.startsWith('0') || text.startsWith('1') ? upce : ean8;
      }
    }
    if (text.isNotEmpty &&
        text.length <= 100 &&
        _code39.hasMatch(text) &&
        RegExp(r'[A-Z]').hasMatch(text)) {
      return code39;
    }
    return code128;
  }

  /// Validates the selected symbology and rejects malformed fixed-length GTINs.
  static bool hasValidCheckDigit(String value, {String? barcodeType}) {
    final text = normalize(value);
    if (text.isEmpty) return false;
    final type = barcodeType ?? detectType(text);
    if (type == code128) return _code128.hasMatch(text);
    if (type == code39) {
      return text.length <= 100 && _code39.hasMatch(text);
    }
    if (!_digits.hasMatch(text)) return false;

    switch (type) {
      case ean13:
        return text.length == 13 && _hasGtinCheckDigit(text);
      case upc:
        return text.length == 12 && _hasGtinCheckDigit(text);
      case ean8:
        return text.length == 8 && _hasGtinCheckDigit(text);
      case itf14:
        return text.length == 14 && _hasGtinCheckDigit(text);
      case upce:
        return _isValidUpce(text);
      default:
        return false;
    }
  }

  static bool _hasGtinCheckDigit(String value) {
    if (value.length < 2) return false;
    var sum = 0;
    for (var i = 0; i < value.length - 1; i++) {
      final digit = int.parse(value[value.length - 2 - i]);
      sum += i.isEven ? digit * 3 : digit;
    }
    final expected = (10 - sum % 10) % 10;
    return expected == int.parse(value[value.length - 1]);
  }

  static bool _isValidUpce(String value) {
    if (value.length != 8 || !_digits.hasMatch(value)) return false;
    final numberSystem = value[0];
    if (numberSystem != '0' && numberSystem != '1') return false;

    final compressed = value.substring(1, 7);
    final checkDigit = value[7];
    final d2 = compressed[0];
    final d3 = compressed[1];
    final d4 = compressed[2];
    final d5 = compressed[3];
    final d6 = compressed[4];
    final d7 = compressed[5];

    final String upcBody = switch (d7) {
      '0' || '1' || '2' =>
        '$numberSystem$d2$d3$d7' + '0000' + '$d4$d5$d6',
      '3' => '$numberSystem$d2$d3$d4' + '00000' + '$d5$d6',
      '4' => '$numberSystem$d2$d3$d4$d5' + '00000' + '$d6',
      _ => '$numberSystem$d2$d3$d4$d5$d6' + '0000' + '$d7',
    };
    return _hasGtinCheckDigit('$upcBody$checkDigit');
  }
}
