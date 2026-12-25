import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon_data.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_control_catalog.dart';
import 'product_module.dart';
import 'product_task_keys.dart';

Iterable<ProductModule> visibleProductModules() {
  if (!sl.isRegistered<AccessCubit>()) return const [];
  final access = sl<AccessCubit>();
  if (!access.state.isReady) return const [];
  return ProductControlCatalog.arrange(
    sl<ProductModuleRegistry>().visible(access.can),
    (module) => module.id,
    ProductControlSurface.quickEdit,
  );
}

AppIconData productModuleIcon(String id) => ProductControlCatalog.iconOf(id);

class ProductQuickActions extends StatelessWidget {
  const ProductQuickActions({
    super.key,
    required this.productId,
    this.onOpen,
    this.enabled = true,
  });
  final int productId;
  final ValueChanged<String>? onOpen;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final modules = visibleProductModules().toList();
    if (modules.isEmpty) return const SizedBox.shrink();
    return AppMenu(
      labelKey: ProductTaskKeys.quickActions,
      tooltipKey: ProductTaskKeys.quickActions,
      icon: AppIcons.expand,
      enabled: enabled,
      entries: [
        for (final module in modules)
          AppMenuEntry(
            label: module.title,
            icon: productModuleIcon(module.id),
            onSelected: () {
              if (onOpen case final open?) {
                open(module.id);
              } else if (sl.isRegistered<ProductTaskLauncher>()) {
                sl<ProductTaskLauncher>().open(
                  context, moduleId: module.id, productId: productId,
                );
              } else {
                context.push(
                  ProductsRoutes.productTaskPath(productId, module.id),
                );
              }
            },
          ),
      ],
    );
  }
}
