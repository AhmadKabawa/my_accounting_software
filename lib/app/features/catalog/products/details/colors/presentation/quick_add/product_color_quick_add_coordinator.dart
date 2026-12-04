import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';

/// CAT-02 colors adapter for the QuickCreate contract.
///
/// The detail-owner import boundary keeps this feature independent of the
/// sibling P2 picker implementation while preserving its permission, route
/// fallback, refresh, and returned-ID behavior.
class ProductColorQuickAddCoordinator {
  const ProductColorQuickAddCoordinator({
    required this.canManage,
    required this.launcher,
    required this.openOwnerRoute,
    required this.refreshAfterReturn,
  });

  final bool canManage;
  final QuickCreateLauncher? launcher;
  final Future<void> Function() openOwnerRoute;
  final Future<void> Function() refreshAfterReturn;

  Future<int?> add() async {
    if (!canManage) return null;
    final currentLauncher = launcher;
    if (currentLauncher != null) {
      final id = await currentLauncher.launch(QuickCreateKind.color);
      if (id != null) await refreshAfterReturn();
      return id;
    }
    await openOwnerRoute();
    await refreshAfterReturn();
    return null;
  }
}
