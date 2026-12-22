import 'package:flutter/widgets.dart';

/// Composition-root bridge for contextual task overlays from other features.
/// No caller may import a catalog screen or a cost repository.
abstract interface class ProductTaskLauncher {
  bool get canOpenCost;
  Future<void> openCost(
    BuildContext context, {
    required int productId,
    required int variantId,
  });
}
