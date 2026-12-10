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
    ];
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
    required String? sizeCode,
    required int? sizeId,
  }) {
    return generate(
      modelCode: modelCode.trim().isEmpty ? 'P$productId' : modelCode,
      colorCode: colorCode == null || colorCode.trim().isEmpty
          ? colorIdentity == null ? 'C0' : 'C$colorIdentity'
          : colorCode,
      sizeCode: sizeCode == null || sizeCode.trim().isEmpty
          ? sizeId == null ? 'S0' : 'S$sizeId'
          : sizeCode,
    );
  }

  static String _token(String value) {
    final token = value
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return token.isEmpty ? 'X' : token;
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
