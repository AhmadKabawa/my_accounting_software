/// Scope keys are typed: persisted task IDs are int; unsaved editor rows use
/// their local identity type and are never coerced into backend variant IDs.
enum VariantScopeKind { wholeProduct, colors, sizes, colorSize, variants }

sealed class VariantScope<T> {
  const VariantScope();
  VariantScopeKind get kind;
}

final class WholeProduct<T> extends VariantScope<T> {
  const WholeProduct();
  @override
  VariantScopeKind get kind => VariantScopeKind.wholeProduct;
}

final class ByColors<T> extends VariantScope<T> {
  ByColors(Iterable<int> ids) : colorIds = Set.unmodifiable(ids);
  final Set<int> colorIds;
  @override
  VariantScopeKind get kind => VariantScopeKind.colors;
}

final class BySizes<T> extends VariantScope<T> {
  BySizes(Iterable<int> ids) : sizeIds = Set.unmodifiable(ids);
  final Set<int> sizeIds;
  @override
  VariantScopeKind get kind => VariantScopeKind.sizes;
}

final class ByColorSize<T> extends VariantScope<T> {
  ByColorSize(Iterable<int> colors, Iterable<int> sizes)
    : colorIds = Set.unmodifiable(colors),
      sizeIds = Set.unmodifiable(sizes);
  final Set<int> colorIds;
  final Set<int> sizeIds;
  @override
  VariantScopeKind get kind => VariantScopeKind.colorSize;
}

final class Variants<T> extends VariantScope<T> {
  Variants(Iterable<T> keys) : ids = Set.unmodifiable(keys);
  final Set<T> ids;
  @override
  VariantScopeKind get kind => VariantScopeKind.variants;
}

final class SingleVariant<T> extends VariantScope<T> {
  const SingleVariant(this.id);
  final T id;
  @override
  VariantScopeKind get kind => VariantScopeKind.variants;
}

class ScopedVariant<T> {
  const ScopedVariant({required this.id, this.colorId, this.sizeId});
  final T id;
  final int? colorId;
  final int? sizeId;
}

abstract final class VariantScopeResolver {
  /// Only actual variants from the current product can be resolved.
  /// Empty dimension sets mean zero targets, never "everything".
  static Set<T> resolve<T>(
    VariantScope<T> scope,
    Iterable<ScopedVariant<T>> variants,
  ) => Set.unmodifiable({
    for (final variant in variants)
      if (switch (scope) {
        WholeProduct<T>() => true,
        ByColors<T>(:final colorIds) => colorIds.contains(variant.colorId),
        BySizes<T>(:final sizeIds) => sizeIds.contains(variant.sizeId),
        ByColorSize<T>(:final colorIds, :final sizeIds) =>
          colorIds.contains(variant.colorId) &&
              sizeIds.contains(variant.sizeId),
        Variants<T>(:final ids) => ids.contains(variant.id),
        SingleVariant<T>(:final id) => id == variant.id,
      })
        variant.id,
  });
}
