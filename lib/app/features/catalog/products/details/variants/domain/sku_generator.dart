abstract final class ProductSkuGenerator {
  static String generate({
    required String modelCode,
    required String colorCode,
    required String sizeCode,
  }) {
    final parts = [
      _token(modelCode),
      _token(colorCode),
      _token(sizeCode),
    ].where((part) => part.isNotEmpty);
    return parts.join('-');
  }

  static String _token(String value) {
    return value
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
  }
}
