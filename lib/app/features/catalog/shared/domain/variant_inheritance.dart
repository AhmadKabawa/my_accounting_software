import 'variant_rollup_calculator.dart';
import 'variant_scope.dart';

enum VariantInheritanceMode { none, automatic, chooseReference }

/// A recommendation, not a financial or persistence operation.
/// The group contains the exact existing reference scope and value partition.
final class VariantInheritance<T> {
  const VariantInheritance({
    required this.mode,
    this.suggested,
    this.options = const [],
  });

  final VariantInheritanceMode mode;
  final RollupGroup<T>? suggested;
  final List<RollupGroup<T>> options;

  static VariantInheritance<T> recommend<T>({
    required MeasureRollup<T> rollup,
    required Iterable<ScopedVariant<T>> referenceVariants,
    required ScopedVariant<T> newVariant,
  }) {
    if (rollup.kind != RollupMeasureKind.value ||
        rollup.missingCount != 0 ||
        rollup.groups.isEmpty ||
        rollup.partitions.length != 1) {
      return VariantInheritance(mode: VariantInheritanceMode.none);
    }
    if (rollup.driver == RollupDriver.uniform && rollup.groups.length == 1) {
      return VariantInheritance(
        mode: VariantInheritanceMode.automatic,
        suggested: rollup.groups.single,
      );
    }
    final byColor = rollup.driver == RollupDriver.color;
    if (!byColor && rollup.driver != RollupDriver.size) {
      return VariantInheritance(mode: VariantInheritanceMode.none);
    }
    final references = referenceVariants.toList(growable: false);
    final target = byColor ? newVariant.colorId : newVariant.sizeId;
    RollupGroup<T>? suggested;
    if (target != null) {
      for (final group in rollup.groups) {
        final ids = VariantScopeResolver.resolve(group.scope, references);
        if (references.any(
          (variant) =>
              ids.contains(variant.id) &&
              (byColor ? variant.colorId : variant.sizeId) == target,
        )) {
          suggested = group;
          break;
        }
      }
    }
    return VariantInheritance(
      mode: VariantInheritanceMode.chooseReference,
      suggested: suggested,
      options: List.unmodifiable(rollup.groups),
    );
  }
}
