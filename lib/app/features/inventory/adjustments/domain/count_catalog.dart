class CountVariant {
  const CountVariant({
    required this.id,
    required this.product,
    required this.sku,
    required this.name,
    required this.active,
    this.color,
    this.size,
    this.unit,
    this.colorId,
    this.sizeId,
    this.unitId,
  });
  final int id, product;
  final int? colorId, sizeId, unitId;
  final String sku, name;
  final String? color, size, unit;
  final bool active;
  String get label => [
    name,
    if (color != null) color!,
    if (size != null) size!,
    sku,
  ].where((s) => s.isNotEmpty).join(' / ');
}

class CountCatalog {
  const CountCatalog(
    this.variants,
    this.products,
    this.categories,
    this.categoryProducts,
  );
  final Map<int, CountVariant> variants;
  final Map<int, String> products, categories;
  final Map<int, Set<int>> categoryProducts;
  List<CountVariant> productVariants(int product) =>
      variants.values.where((v) => v.product == product && v.active).toList();
}
