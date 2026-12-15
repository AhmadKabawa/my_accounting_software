abstract final class ProductSkuGenerator {
  static String generate({
    required String modelCode,
    required String colorCode,
    required String sizeCode,
  }) {
    final parts = [_token(modelCode), _token(colorCode), _token(sizeCode)];
    return parts.join('-');
  }

  /// Variant SKU with stable identifiers when a catalog code is absent.
  ///
  /// Composite colors deliberately use their product-color identity until a
  /// canonical component-code aggregation rule is approved.
  static String generateVariant({
    required int productId,
    required String modelCode,
    required String? colorCode,
    required String? colorIdentity,
    required int? colorOrdinal,
    required String? sizeCode,
    required int? sizeId,
  }) {
    final model = _token(modelCode);
    final color = _token(colorCode ?? '', allowStar: true);
    final size = _token(sizeCode ?? '');
    return [
      model.isEmpty ? 'P$productId' : model,
      color.isNotEmpty
          ? color
          : colorIdentity != null
              ? 'C$colorIdentity'
              : colorOrdinal != null
                  ? 'C$colorOrdinal'
                  : 'NC',
      size.isNotEmpty ? size : sizeId == null ? 'NS' : 'S$sizeId',
    ].join('-');
  }

  static bool isValidVariantSku(String value) =>
      value.length <= 100 && RegExp(r'^[A-Z0-9*-]+
    final used = existing.map((value) => value.trim().toUpperCase()).toSet();
    if (!used.contains(candidate.toUpperCase())) return candidate;
    var suffix = 2;
    while (used.contains('$candidate-$suffix'.toUpperCase())) {
      suffix++;
    }
    return '$candidate-$suffix';
  }

  static String _token(String value, {bool allowStar = false}) {
    final token = value
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(allowStar ? r'[^A-Z0-9*]' : r'[^A-Z0-9]'), '');
    return token;
  }
}

class ProductSkuDraft {
  ProductSkuDraft({
    String modelCode = '',
    String colorCode = '',
    String sizeCode = '',
  }) : _modelCode = modelCode,
       _colorCode = colorCode,
       _sizeCode = sizeCode;

  String _modelCode;
  String _colorCode;
  String _sizeCode;
  String _manualSku = '';
  bool _manualOverride = false;

  String get generatedSku => ProductSkuGenerator.generate(
    modelCode: _modelCode,
    colorCode: _colorCode,
    sizeCode: _sizeCode,
  );

  String get manualSku => _manualOverride ? _manualSku : generatedSku;
  bool get hasManualOverride => _manualOverride;

  void updateParts({
    String? modelCode,
    String? colorCode,
    String? sizeCode,
  }) {
    _modelCode = modelCode ?? _modelCode;
    _colorCode = colorCode ?? _colorCode;
    _sizeCode = sizeCode ?? _sizeCode;
  }

  void updateManualSku(String value) {
    _manualSku = value.trim();
    _manualOverride = _manualSku.isNotEmpty && _manualSku != generatedSku;
  }
}
).hasMatch(value);

  static String unique(String candidate, Iterable<String> existing) {
    final used = existing.map((value) => value.trim().toUpperCase()).toSet();
    if (!used.contains(candidate.toUpperCase())) return candidate;
    var suffix = 2;
    while (used.contains('$candidate-$suffix'.toUpperCase())) {
      suffix++;
    }
    return '$candidate-$suffix';
  }

  static String _token(String value) {
    final token = value
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return token;
  }
}

class ProductSkuDraft {
  ProductSkuDraft({
    String modelCode = '',
    String colorCode = '',
    String sizeCode = '',
  }) : _modelCode = modelCode,
       _colorCode = colorCode,
       _sizeCode = sizeCode;

  String _modelCode;
  String _colorCode;
  String _sizeCode;
  String _manualSku = '';
  bool _manualOverride = false;

  String get generatedSku => ProductSkuGenerator.generate(
    modelCode: _modelCode,
    colorCode: _colorCode,
    sizeCode: _sizeCode,
  );

  String get manualSku => _manualOverride ? _manualSku : generatedSku;
  bool get hasManualOverride => _manualOverride;

  void updateParts({
    String? modelCode,
    String? colorCode,
    String? sizeCode,
  }) {
    _modelCode = modelCode ?? _modelCode;
    _colorCode = colorCode ?? _colorCode;
    _sizeCode = sizeCode ?? _sizeCode;
  }

  void updateManualSku(String value) {
    _manualSku = value.trim();
    _manualOverride = _manualSku.isNotEmpty && _manualSku != generatedSku;
  }
}
