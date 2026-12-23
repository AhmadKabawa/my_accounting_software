enum CostAdjustmentScopeKind { product, colors, sizes, colorSize, variants }

class CostAdjustmentScope {
  const CostAdjustmentScope({
    required this.kind,
    required this.colors,
    required this.sizes,
    this.sku,
  });

  final CostAdjustmentScopeKind kind;
  final List<String> colors;
  final List<String> sizes;
  final String? sku;

  factory CostAdjustmentScope.fromJson(
    Map<Object?, Object?> json, {
    String? sku,
  }) {
    List<String> names(String key) =>
        List.unmodifiable((json[key] as List? ?? const []).whereType<String>());
    return CostAdjustmentScope(
      kind: switch (json['type']) {
        'wholeProduct' => CostAdjustmentScopeKind.product,
        'byColors' => CostAdjustmentScopeKind.colors,
        'bySizes' => CostAdjustmentScopeKind.sizes,
        'byColorSize' => CostAdjustmentScopeKind.colorSize,
        _ => CostAdjustmentScopeKind.variants,
      },
      colors: names('color_names'),
      sizes: names('size_names'),
      sku: sku,
    );
  }
}
