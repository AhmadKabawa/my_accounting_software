import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_expander.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_profile.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_quick_actions.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_list_query.dart';
import '../cubit/products_list_cubit.dart';
import '../localization/products_keys.dart';
import '../routing/products_routes.dart';
import 'product_card.dart';
import 'product_identity.dart';
import 'product_table_columns.dart';

class ProductsDataSection extends StatefulWidget {
  const ProductsDataSection({super.key, required this.data});

  final CrudDataContext<Product, ProductListQuery, ProductsListCubit> data;

  @override
  State<ProductsDataSection> createState() => _ProductsDataSectionState();
}

class _ProductsDataSectionState extends State<ProductsDataSection> {
  final _expanded = <Object>{};

  @override
  void didUpdateWidget(covariant ProductsDataSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.query != widget.data.query) _expanded.clear();
  }

  Widget _line(Product product, Widget identity) {
    if (!AppConfig.productRollups) return identity;
    return ProductLine(
      profile: ProductLineProfile.catalog,
      identity: identity,
      rollups: product.rollups,
      unavailable: product.rollupsUnavailable,
      expanded: _expanded.contains(product.id),
      onToggle: () => setState(() {
        if (!_expanded.remove(product.id)) _expanded.add(product.id);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return CrudDataSection<Product, ProductListQuery, ProductsListCubit>(
      data: data,
      columns: productTableColumns(
        identityBuilder: (_, item) => _line(item, ProductIdentity(item)),
      ),
      labels: const CrudLabels(edit: ProductsKeys.productName),
      cardBuilder: (_, item) => _line(item, ProductCard(item)),
      gridBuilder: (_, item) => _line(item, ProductCard.tile(item)),
      expansion: AppConfig.productRollups
          ? DataRowExpansion(
              expandedIds: Set.unmodifiable(_expanded),
              builder: (_, item) => ProductLineExpander(
                productId: item.id,
                repository: sl<ProductContextRepository>(),
                access: sl<AccessCubit>(),
                launcher: sl<ProductTaskLauncher>(),
                onTaskClosed: data.onRetry,
              ),
            )
          : null,
      extraRowActions: (context, product) => [
        for (final module in visibleProductModules())
          AppRowAction(
            icon: AppIcons.more,
            labelKey: module.title,
            onPressed: () async {
              await sl<ProductTaskLauncher>().open(
                context,
                moduleId: module.id,
                productId: product.id,
              );
              if (mounted) data.onRetry();
            },
          ),
        AppRowAction(
          icon: AppIcons.visibility,
          labelKey: ProductsKeys.viewDetails,
          onPressed: () =>
              context.push(ProductsRoutes.productDetailsPath(product.id)),
        ),
        AppRowAction(
          icon: AppIcons.copy,
          labelKey: ProductsKeys.copyProduct,
          onPressed: () => Clipboard.setData(ClipboardData(text: product.name)),
        ),
      ],
      icon: AppIcons.products,
      emptyTitleKey: ProductsKeys.empty,
      emptyDescriptionKey: ProductsKeys.emptyDescription,
      noResultsTitleKey: ProductsKeys.noResults,
      noResultsDescriptionKey: ProductsKeys.noResultsDescription,
      onRowTap: (product) {
        final rowContext = data.context;
        if (rowContext != null) {
          rowContext.push(ProductsRoutes.productDetailsPath(product.id));
        }
      },
    );
  }
}
