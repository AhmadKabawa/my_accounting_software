import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/ensure_variants_section.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_filters.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_support.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/view_mode_switcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_labels.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_variant_split_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

class ProductSalesUnitsToolbar extends StatefulWidget {
  const ProductSalesUnitsToolbar({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductSalesUnitsToolbar> createState() =>
      _ProductSalesUnitsToolbarState();
}

class _ProductSalesUnitsToolbarState extends State<ProductSalesUnitsToolbar> {
  late final TextEditingController _search;
  VariantsSectionCubit? _variants;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: widget.scope.salesUnitsViewController?.state.query.search ?? '',
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.scope.canManage ||
        widget.scope.readOnly ||
        _variants != null ||
        widget.scope.productId == null) {
      return;
    }
    _variants = ensureVariantsSection(context, widget.scope);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) return const SizedBox.shrink();
    final variants = _variants;
    if (variants == null) {
      return AnimatedBuilder(
        animation: Listenable.merge([controller, widget.scope.salesUnitsPrimaryActionsRevision]),
        builder: (context, _) => _toolbar(context, controller, null),
      );
    }
    return BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
      bloc: variants,
      builder: (context, state) => AnimatedBuilder(
        animation: controller,
        builder: (context, _) => _toolbar(context, controller, state),
      ),
    );
  }

  Widget _toolbar(
    BuildContext context,
    SalesUnitsViewController controller,
    VariantsSectionState? variants,
  ) {
    final viewState = controller.state;
    final query = viewState.query;
    if (_search.text != query.search) {
      _search.value = TextEditingValue(
        text: query.search,
        selection: TextSelection.collapsed(offset: query.search.length),
      );
    }
    final canViewCosts = sl<AccessCubit>().can(const Permission('costs.view'));
    final canManagePricing = sl<AccessCubit>().can(
      const Permission('pricing.manage'),
    );
    final canManageCatalog = widget.scope.canManage && !widget.scope.readOnly;
    final colors = variants?.colors ?? const [];
    final sizes = variants?.sizes ?? const [];
    final sortOptions = ProductSalesUnitsToolbarSupport.sortOptions(viewState.activeTab, canViewCosts);
    final matrixAvailable = colors.isNotEmpty && sizes.isNotEmpty;
    final modes = switch (viewState.activeTab) {
      SalesUnitsTab.variants => [
        if (matrixAvailable) AppViewMode.grid,
        AppViewMode.table,
      ],
      SalesUnitsTab.quantity => [
        AppViewMode.table,
        AppViewMode.cards,
        if (matrixAvailable) AppViewMode.grid,
      ],
      _ => const <AppViewMode>[],
    };
    final selectedMode = viewState.viewMode ??
        (viewState.activeTab == SalesUnitsTab.variants && matrixAvailable
            ? AppViewMode.grid
            : AppViewMode.table);
    final canSelect = switch (viewState.activeTab) {
      SalesUnitsTab.variants || SalesUnitsTab.barcode => canManageCatalog,
      SalesUnitsTab.price =>
        (canManagePricing && !widget.scope.readOnly) || widget.scope.canManage,
      // Quantity is read-only: there is no bulk action to select rows for.
      SalesUnitsTab.quantity || SalesUnitsTab.summary => false,
    };
    final isVariants = viewState.activeTab == SalesUnitsTab.variants;
    final primaryActionCallback =
        widget.scope.salesUnitsPrimaryActions[viewState.activeTab];
    final canRunPrimaryAction = switch (viewState.activeTab) {
      SalesUnitsTab.price =>
        (canManagePricing || canManageCatalog) &&
        viewState.selectionMode &&
        viewState.selectedRowKeys.any(
          (key) => SalesUnitsRowKey.tryParse(key) is SavedSalesUnitsRowKey,
        ),
      SalesUnitsTab.barcode => canManageCatalog && primaryActionCallback != null,
      _ => false,
    };
    final safeSelectedMode = modes.contains(selectedMode)
        ? selectedMode
        : modes.isEmpty
            ? AppViewMode.table
            : modes.first;
    final primaryAction = switch (viewState.activeTab) {
      SalesUnitsTab.price => (
          SalesUnitsKeys.primaryActionPrice,
          AppIcons.sale,
        ),
      SalesUnitsTab.barcode => (
          SalesUnitsKeys.primaryActionBarcode,
          AppIcons.scan,
        ),
      SalesUnitsTab.quantity => (
          SalesUnitsKeys.primaryActionQuantity,
          AppIcons.tableView,
        ),
      SalesUnitsTab.summary => (
          SalesUnitsKeys.primaryActionSummary,
          AppIcons.info,
        ),
      SalesUnitsTab.variants => (
          SalesUnitsKeys.addNewVariant,
          AppIcons.add,
        ),
    };
    final actions = <Widget>[
      if (modes.length > 1)
        ViewModeSwitcher(
          modes: modes,
          selected: safeSelectedMode,
          labelBuilder: isVariants
              ? (mode) => mode == AppViewMode.grid
                    ? ProductVariantsKeys.matrixView
                    : ProductVariantsKeys.listView
              : null,
          onChanged: controller.setViewMode,
        )
      else
        AppIconButton(
          ViewModeSwitcher.iconOf(safeSelectedMode),
          tooltipKey: SalesUnitsKeys.viewTable,
          onPressed: null,
        ),
      AppIconButton(
        AppIcons.gridView,
        tooltipKey: SalesUnitsKeys.generateVariants,
        onPressed: isVariants && matrixAvailable && safeSelectedMode != AppViewMode.grid
            ? () => controller.setViewMode(AppViewMode.grid)
            : null,
      ),
      if (isVariants && canManageCatalog)
        ProductSalesUnitsVariantSplitButton(
          scope: widget.scope,
          variants: _variants,
        )
      else
        AppIconButton(
          primaryAction.$2,
          tooltipKey: primaryAction.$1,
          onPressed: canRunPrimaryAction ? primaryActionCallback : null,
        ),
    ];
    return FilterBar(
      searchController: _search,
      searchHintKey: SalesUnitsKeys.searchHint,
      onSearchChanged: controller.setSearch,
      activeFilters: ProductSalesUnitsToolbarSupport.activeFilters(
        context,
        controller,
        colorNamesByKey: SalesUnitsVariantLabels.colors(widget.scope),
        sizeNamesById: SalesUnitsVariantLabels.sizes(widget.scope),
      ),
      onClearAll: controller.clearFilters,
      sorts: query.sorts,
      sortOptions: sortOptions,
      defaultSorts: ProductSalesUnitsToolbarSupport.defaultSorts(viewState.activeTab),
      maxSorts: sortOptions.length,
      onSortsChanged: controller.setSorts,
      // Same place as the CRUD list pages; disabled instead of removed.
      searchSuffix: Semantics(
        selected: canSelect && viewState.selectionMode,
        child: AppIconButton(
          AppIcons.checklist,
          tooltipKey: viewState.selectionMode
              ? SalesUnitsKeys.finishSelection
              : SalesUnitsKeys.selectRows,
          variant: canSelect && viewState.selectionMode
              ? AppButtonVariant.primary
              : AppButtonVariant.text,
          onPressed: canSelect ? controller.toggleSelectionMode : null,
        ),
      ),
      filterControls: ProductSalesUnitsToolbarFilters.build(
        controller,
        variants,
        canViewCosts,
      ),
      // Everything that differs between tabs goes after sort and filters,
      // so search, sort and filters never move.
      trailing: actions.isEmpty
          ? null
          : Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
    );
  }


}
