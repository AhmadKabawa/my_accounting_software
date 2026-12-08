abstract final class ProductSkuGenerator {
  static String generate({
    required String modelCode,
    required String colorCode,
    required String sizeCode,
  }) {
    final model = _token(modelCode, 'X');
    final color = _token(colorCode, 'X');
    final size = _token(sizeCode, 'X');
    return '$model-$color-$size';
  }

  static String _token(String value, String fallback) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return fallback;
    return trimmed
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '')
        .replaceAll(RegExp(r'^$'), fallback);
  }
}
