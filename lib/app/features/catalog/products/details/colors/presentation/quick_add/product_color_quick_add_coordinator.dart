import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';

/// CAT-02 colors adapter for the shared Core quick-create contract.
/// The composite color editor remains owned by the product colors tab.
class ProductColorQuickAddCoordinator {
  const ProductColorQuickAddCoordinator({
    required this.canManage,
    required this.launcher,
    required this.refreshAfterReturn,
  });

  final bool canManage;
  final QuickCreateLauncher? launcher;
  final Future<void> Function() refreshAfterReturn;

  Future<int?> add() async {
    if (!canManage) return null;
    final currentLauncher = launcher;
    if (currentLauncher == null) return null;
    final id = await currentLauncher.launch(QuickCreateKind.color);
    if (id != null) await refreshAfterReturn();
    return id;
  }
}

// LEGACY: لا تستخدمه في كود جديد. المرجع: docs/ui/selection-components.md
