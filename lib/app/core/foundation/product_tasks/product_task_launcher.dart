import 'package:flutter/widgets.dart';

/// Composition-root bridge for contextual task overlays from other features.
/// No caller may import a catalog screen or a cost repository.
abstract interface class ProductTaskLauncher {
  bool canOpen(String moduleId);

  /// Null scope means the whole product; an empty set is never a whole scope.
  Future<void> open(
    BuildContext context, {
    required String moduleId,
    required int productId,
    Set<int>? scope,
    bool historyOnly = false,
    bool readOnly = false,
  });

  bool get canOpenCost;
  Future<void> openCost(
    BuildContext context, {
    required int productId,
    required int variantId,
  });
}
