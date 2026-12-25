import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_screen.dart';

class ProductTaskLauncherImpl implements ProductTaskLauncher {
  const ProductTaskLauncherImpl({
    required this.access,
    required this.registry,
    required this.contextRepository,
  });
  final AccessCubit access;
  final ProductModuleRegistry registry;
  final ProductContextRepository contextRepository;
  @override
  bool canOpen(String moduleId) =>
      access.state.isReady && registry.resolve(moduleId, access.can) != null;

  @override
  bool get canOpenCost => canOpen('cost');

  @override
  Future<void> openCost(
    BuildContext context, {
    required int productId,
    required int variantId,
  }) =>
      open(context, moduleId: 'cost', productId: productId, scope: {variantId});

  @override
  Future<void> open(
    BuildContext context, {
    required String moduleId,
    required int productId,
    Set<int>? scope,
    bool historyOnly = false,
    bool readOnly = false,
  }) async {
    if (!canOpen(moduleId) ||
        productId <= 0 ||
        (scope != null && (scope.isEmpty || scope.any((id) => id <= 0))))
      return;
    final module = registry.resolve(moduleId, access.can);
    final target = scope == null
        ? const WholeProduct<int>()
        : scope.length == 1
        ? SingleVariant<int>(scope.single)
        : Variants<int>(scope);
    if (module == null || !module.scopes.contains(target.kind)) return;
    Widget task(BuildContext panelContext) => ProductTaskScreen(
      productId: productId,
      module: module,
      registry: registry,
      access: access,
      repository: contextRepository,
      initialScope: target,
      historyOnly: historyOnly,
      readOnly: readOnly,
      onClose: () => Navigator.of(panelContext).pop(),
    );
    // Phone and tablet get a bottom sheet; a wide screen gets a side panel.
    if (!context.ui.screen.isDesktop) {
      await WorkPanelHost.showSheet<void>(
        context,
        allowDrag: false,
        builder: task,
      );
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Material(
          child: SizedBox(
            width: dialogContext.ui.size.width(
              AppComponentSize.workPanelWide,
              mode: ResponsiveMode.adaptiveOnly,
            ),
            height: double.infinity,
            child: SafeArea(child: task(dialogContext)),
          ),
        ),
      ),
    );
  }
}
