import 'product_rollup_repository.dart';
import 'variant_scope.dart';

class ProductContextDimension {
  const ProductContextDimension({
    required this.id,
    required this.name,
    required this.count,
    this.swatchHex,
  });
  final int id;
  final String name;
  final int count;
  final String? swatchHex;
}

class ProductContextVariant {
  const ProductContextVariant({
    required this.id,
    required this.sku,
    required this.active,
    this.colorId,
    this.sizeId,
  });
  final int id;
  final String sku;
  final bool active;
  final int? colorId;
  final int? sizeId;
  ScopedVariant<int> get scoped =>
      ScopedVariant(id: id, colorId: colorId, sizeId: sizeId);
}

class ProductContext {
  ProductContext({
    required this.id,
    required this.name,
    required this.modelCode,
    required this.status,
    required this.activeCount,
    required this.inactiveCount,
    required Iterable<ProductContextDimension> colors,
    required Iterable<ProductContextDimension> sizes,
    required Iterable<ProductContextVariant> variants,
    this.primaryImage,
    this.costUniform,
    this.priceUniform = const {},
    this.rollups = const [],
  }) : colors = List.unmodifiable(colors),
       sizes = List.unmodifiable(sizes),
       variants = List.unmodifiable(variants);
  final int id;
  final String name;
  final String? modelCode;
  final String status;
  final String? primaryImage;
  final int activeCount;
  final int inactiveCount;
  final List<ProductContextDimension> colors;
  final List<ProductContextDimension> sizes;
  final List<ProductContextVariant> variants;
  final bool? costUniform;
  final Map<int, bool> priceUniform;
  final List<ProductRollup> rollups;
  Iterable<ScopedVariant<int>> get scopeRows => variants.map((v) => v.scoped);

  ProductContext withRollups(List<ProductRollup> measures) => ProductContext(
    id: id,
    name: name,
    modelCode: modelCode,
    status: status,
    primaryImage: primaryImage,
    activeCount: activeCount,
    inactiveCount: inactiveCount,
    colors: colors,
    sizes: sizes,
    variants: variants,
    costUniform: costUniform,
    priceUniform: priceUniform,
    rollups: List.unmodifiable(measures),
  );
}
