import 'product_activity.dart';
import 'product_context.dart';
import 'variant_scope.dart';

/// Labels a recorded set only when it exactly matches the current dimensions.
/// Missing historical variants keep their count rather than gaining new labels.
final class ProductActivityScope {
  const ProductActivityScope({
    required this.kind,
    this.colors = const [],
    this.sizes = const [],
    this.sku,
  });

  final VariantScopeKind kind;
  final List<String> colors;
  final List<String> sizes;
  final String? sku;

  static ProductActivityScope? describe(
    ProductActivity event,
    ProductContext product,
  ) {
    final rawIds = event.scope['variant_ids'];
    if (rawIds is! List) return null;
    final ids = rawIds.whereType<int>().toSet();
    if (ids.isEmpty || ids.length != event.variantCount) return null;
    final variants = product.variants
        .where((row) => ids.contains(row.id))
        .toList();
    if (variants.length != ids.length) return null;
    if (variants.length == product.variants.length) {
      return const ProductActivityScope(kind: VariantScopeKind.wholeProduct);
    }

    final colors = {for (final row in variants) ?row.colorId};
    final sizes = {for (final row in variants) ?row.sizeId};
    final colorNames = [
      for (final item in product.colors)
        if (colors.contains(item.id)) item.name,
    ];
    final sizeNames = [
      for (final item in product.sizes)
        if (sizes.contains(item.id)) item.name,
    ];
    bool matches(VariantScope<int> scope) {
      final resolved = VariantScopeResolver.resolve(scope, product.scopeRows);
      return resolved.length == ids.length && resolved.containsAll(ids);
    }

    if (colorNames.isNotEmpty &&
        colorNames.length == colors.length &&
        matches(ByColors<int>(colors))) {
      return ProductActivityScope(
        kind: VariantScopeKind.colors,
        colors: colorNames,
      );
    }
    if (sizeNames.isNotEmpty &&
        sizeNames.length == sizes.length &&
        matches(BySizes<int>(sizes))) {
      return ProductActivityScope(
        kind: VariantScopeKind.sizes,
        sizes: sizeNames,
      );
    }
    if (colorNames.isNotEmpty &&
        sizeNames.isNotEmpty &&
        colorNames.length == colors.length &&
        sizeNames.length == sizes.length &&
        matches(ByColorSize<int>(colors, sizes))) {
      return ProductActivityScope(
        kind: VariantScopeKind.colorSize,
        colors: colorNames,
        sizes: sizeNames,
      );
    }
    if (variants.length == 1 && variants.single.sku.isNotEmpty) {
      return ProductActivityScope(
        kind: VariantScopeKind.variants,
        sku: variants.single.sku,
      );
    }
    return null;
  }
}
