import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/rollup_chips.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_alert.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_screen.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';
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
import 'product_grid_expansion_panel.dart';

part 'products_grid_expansion.part.dart';

class ProductsDataSection extends StatefulWidget {
  const ProductsDataSection({super.key, required this.data});

  final CrudDataContext<Product, ProductListQuery, ProductsListCubit> data;

  @override
  State<ProductsDataSection> createState() => _ProductsDataSectionState();
}

class _ProductsDataSectionState extends State<ProductsDataSection> {
  final _expanded = <Object>{};
  Widget? _dockedPanel;
  int? _gridProductId;
  final _rowRevisions = <int, int>{};
  Completer<void>? _closed;

  @override
  void dispose() {
    _closed?.complete();
    super.dispose();
  }

  Future<void> _openTask(
    BuildContext context,
    Product product,
    String moduleId,
    double width,
  ) async {
    if (_dockedPanel != null) return;
    if (!WorkPanelHost.canDock(context, width)) {
      await sl<ProductTaskLauncher>().open(
        context,
        productId: product.id,
        moduleId: moduleId,
      );
      if (mounted) _taskClosed(product.id, moduleId, fromExpander: false);
      return;
    }
    final access = sl<AccessCubit>();
    final module = sl<ProductModuleRegistry>().resolve(moduleId, access.can);
    if (module == null ||
        !module.scopes.contains(VariantScopeKind.wholeProduct))
      return;
    final closed = Completer<void>();
    setState(() {
      _closed = closed;
      _dockedPanel = ProductTaskScreen(
        productId: product.id,
        module: module,
        registry: sl<ProductModuleRegistry>(),
        access: access,
        repository: sl<ProductContextRepository>(),
        initialScope: const WholeProduct<int>(),
        onClose: () {
          if (!mounted) return;
          setState(() {
            _dockedPanel = null;
            _closed = null;
          });
          closed.complete();
          _taskClosed(product.id, moduleId, fromExpander: false);
        },
      );
    });
    await closed.future;
  }

  @override
  void didUpdateWidget(covariant ProductsDataSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.query != widget.data.query) {
      _expanded.clear();
      _rowRevisions.clear();
    }
  }

  void _update(VoidCallback change) => setState(change);

  void _toggle(int id) => setState(() {
    if (!_expanded.remove(id)) _expanded.add(id);
  });

  /// Card and grid body: identity, then the closed measures.
  Widget _line(Product product, Widget identity, {VoidCallback? gridToggle}) {
    return ProductLine(
      profile: ProductLineProfile.catalog,
      identity: identity,
      rollups: product.rollups,
      unavailable: product.rollupsUnavailable,
      expanded: gridToggle == null
          ? _expanded.contains(product.id)
          : _gridProductId == product.id,
      onToggle: gridToggle ?? () => _toggle(product.id),
    );
  }

  /// Name cell of the table: identity and the disclosure button only.
  Widget _nameCell(Product product) {
    final identity = ProductIdentity(product);
    final open = _expanded.contains(product.id);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              identity,
              if (!open && ProductLineAlert.labelFor(product.rollups) != null)
                ProductLineAlert(rollups: product.rollups),
            ],
          ),
        ),
        AppIconButton(
          open ? AppIcons.collapse : AppIcons.expand,
          tooltipKey: open
              ? ProductTaskKeys.collapseVariants
              : ProductTaskKeys.expandVariants,
          onPressed: () => _toggle(product.id),
        ),
      ],
    );
  }

  Widget _measure(Product product, ProductRollupMeasure measure) => RollupChips(
    rollups: [
      for (final rollup in product.rollups)
        if (rollup.measure == measure) rollup,
    ],
    unavailable: product.rollupsUnavailable,
    showTitle: false,
    showIssueDetails: _expanded.contains(product.id),
  );

  Widget _expander(Product product) => ProductLineExpander(
    key: ValueKey(product.id),
    productId: product.id,
    repository: sl<ProductContextRepository>(),
    access: sl<AccessCubit>(),
    facts: sl.isRegistered<ProductVariantFactsRepository>()
        ? sl<ProductVariantFactsRepository>()
        : null,
    launcher: sl<ProductTaskLauncher>(),
    refreshRevision: _rowRevisions[product.id] ?? 0,
    onTaskModuleClosed: (id) => _taskClosed(product.id, id, fromExpander: true),
  );

  void _taskClosed(int productId, String moduleId, {required bool fromExpander}) {
    if (!const {'price', 'cost'}.contains(moduleId)) {
      widget.data.onRetry();
      return;
    }
    if (!fromExpander) {
      setState(() {
        _rowRevisions[productId] = (_rowRevisions[productId] ?? 0) + 1;
      });
    }
    unawaited(widget.data.cubit.refreshProductRollups(productId));
  }

  bool _canSee(List<Permission> permissions) =>
      sl.isRegistered<AccessCubit>() && sl<AccessCubit>().canAny(permissions);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => WorkPanelHost(
      panel: _dockedPanel,
      content: _list(context, constraints.maxWidth),
    ),
  );

  Widget _list(BuildContext context, double width) {
    final data = widget.data;
    return CrudDataSection<Product, ProductListQuery, ProductsListCubit>(
      data: data,
      columns: productTableColumns(
        identityBuilder: (_, item) => _nameCell(item),
        priceBuilder:
            _canSee(const [
              Permission('sales.view'),
              Permission('pricing.manage'),
            ])
            ? (_, item) => _measure(item, ProductRollupMeasure.price)
            : null,
        quantityBuilder: _canSee(const [Permission('inventory.view')])
            ? (_, item) => _measure(item, ProductRollupMeasure.quantity)
            : null,
      ),
      labels: const CrudLabels(edit: ProductsKeys.productName),
      cardBuilder: (_, item) => _line(item, ProductCard(item)),
      gridBuilder: (tileContext, item) => _line(
        item,
        ProductCard.tile(item),
        gridToggle: () => _openGridExpansion(tileContext, item, width),
      ),
      expansion: data.mode == AppViewMode.grid
          ? null
          : DataRowExpansion(
              expandedIds: Set.unmodifiable(_expanded),
              builder: (_, item) => _expander(item),
            ),
      extraRowActions: (context, product) => [
        for (final module in visibleProductModules())
          AppRowAction(
            icon: productModuleIcon(module.id),
            labelKey: module.title,
            onPressed: _dockedPanel != null
                ? null
                : () => _openTask(context, product, module.id, width),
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
