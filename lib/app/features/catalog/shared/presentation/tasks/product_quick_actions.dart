import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'product_module.dart';
import 'product_task_keys.dart';

Iterable<ProductModule> visibleProductModules() {
  if (!AppConfig.productWorkPanel) return const [];
  final access = sl<AccessCubit>();
  return sl<ProductModuleRegistry>().visible(access.can);
}

class ProductQuickActions extends StatelessWidget {
  const ProductQuickActions({super.key, required this.productId});
  final int productId;
  @override
  Widget build(BuildContext context) {
    final modules = visibleProductModules().toList();
    if (modules.isEmpty) return const SizedBox.shrink();
    return AppMenu(
      labelKey: ProductTaskKeys.quickActions,
      tooltipKey: ProductTaskKeys.quickActions,
      icon: AppIcons.expand,
      entries: [
        for (final module in modules)
          AppMenuEntry(
            label: module.title,
            onSelected: () => context.push(
              ProductsRoutes.productTaskPath(productId, module.id),
            ),
          ),
      ],
    );
  }
}
