import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_work_panel_access.dart';
import 'package:flutter/widgets.dart';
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
  bool get canOpenCost =>
      AppConfig.productWorkPanel &&
      ProductWorkPanelAccess.enabledFor(access.state) &&
      registry.resolve('cost', access.can) != null;

  @override
  Future<void> openCost(
    BuildContext context, {
    required int productId,
    required int variantId,
  }) async {
    if (!canOpenCost || productId <= 0 || variantId <= 0) return;
    final module = registry.resolve('cost', access.can);
    if (module == null) return;
    await WorkPanelHost.showSheet<void>(
      context,
      allowDismiss: false,
      builder: (sheetContext) => ProductTaskScreen(
        productId: productId,
        module: module,
        access: access,
        repository: contextRepository,
        initialScope: SingleVariant<int>(variantId),
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }
}
