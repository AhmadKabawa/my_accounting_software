import 'package:barcode/barcode.dart' as barcode_lib;

/// Supported linear barcode standards shared by all print encoders.
enum BarcodeSymbology {
  ean13,
  ean8,
  upcA,
  upcE,
  code128,
  code39,
  itf14;

  /// Parses the canonical names used by existing print documents.
  static BarcodeSymbology? tryParse(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'EAN13':
        return ean13;
      case 'EAN8':
        return ean8;
      case 'UPC':
      case 'UPCA':
        return upcA;
      case 'UPCE':
        return upcE;
      case 'CODE128':
        return code128;
      case 'CODE39':
        return code39;
      case 'ITF14':
        return itf14;
      default:
        return null;
    }
  }

  /// Validates a value using the selected barcode implementation.
  bool isValid(String value) => _barcode.isValid(value);

  /// Returns drawing primitives for the bars-only barcode.
  Iterable<barcode_lib.BarcodeElement> makeBars(
    String value, {
    required double width,
    required double height,
  }) {
    if (!isValid(value)) return const [];
    return _barcode.make(
      value,
      width: width,
      height: height,
      drawText: false,
    );
  }

  /// Returns an SVG bars-only representation, or null for invalid values.
  String? toSvg(String value, {double width = 360, double height = 110}) {
    if (!isValid(value)) return null;
    return _barcode.toSvg(
      value, width: width, height: height, drawText: false,
    );
  }

  barcode_lib.Barcode get _barcode => switch (this) {
    ean13 => barcode_lib.Barcode.ean13(),
    ean8 => barcode_lib.Barcode.ean8(),
    upcA => barcode_lib.Barcode.upcA(),
    upcE => barcode_lib.Barcode.upcE(),
    code128 => barcode_lib.Barcode.code128(),
    code39 => barcode_lib.Barcode.code39(),
    itf14 => barcode_lib.Barcode.itf14(),
  };
}
