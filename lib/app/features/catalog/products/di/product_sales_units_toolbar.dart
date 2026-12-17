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
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_variant_split_button.dart';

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
    final variants = ensureVariantsSection(context, widget.scope);
    _variants = variants;
    if (variants != null &&
        widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.variants] == null) {
      final scope = widget.scope;
      scope.salesUnitsPanelOpeners[SalesUnitsTab.variants] = (_) {
        scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
        scope.desktopSidePanel.value = (panelContext) => Padding(
          padding: EdgeInsets.all(panelContext.ui.spacing.md),
          child: ProductSalesUnitsVariantSplitButton(
            scope: scope,
            variants: variants,
          ),
        );
      };
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) scope.salesUnitsPrimaryActionsRevision.value++;
      });
    }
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
        animation: Listenable.merge([
          controller,
          widget.scope.salesUnitsTableController!,
          widget.scope.salesUnitsPrimaryActionsRevision,
        ]),
        builder: (context, _) => _toolbar(context, controller, null),
      );
    }
    return BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
      bloc: variants,
      builder: (context, state) => AnimatedBuilder(
        animation: Listenable.merge([
          controller,
          widget.scope.salesUnitsTableController!,
          widget.scope.salesUnitsPrimaryActionsRevision,
        ]),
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
    final canManageCatalog = widget.scope.canManage && !widget.scope.readOnly;
    final canManagePricing = sl<AccessCubit>().can(
      const Permission('pricing.manage'),
    );
    final canSelect = switch (viewState.activeTab) {
      SalesUnitsTab.variants || SalesUnitsTab.barcode => canManageCatalog,
      SalesUnitsTab.price =>
        (canManagePricing && !widget.scope.readOnly) || widget.scope.canManage,
      SalesUnitsTab.quantity => canManageCatalog || canManagePricing,
      SalesUnitsTab.summary => false,
    };
    final selectedCount = viewState.selectedRowKeys.length;
    final visibleKeys = widget.scope.salesUnitsTableController!
        .visibleRowKeysFor(viewState.activeTab);
    final hiddenSelectedCount =
        viewState.selectedRowKeys.difference(visibleKeys).length;
    final sortOptions = ProductSalesUnitsToolbarSupport.sortOptions(
      viewState.activeTab,
      canViewCosts,
    );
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
      defaultSorts: ProductSalesUnitsToolbarSupport.defaultSorts(
        viewState.activeTab,
      ),
      maxSorts: sortOptions.length,
      onSortsChanged: controller.setSorts,
      searchSuffix: canSelect
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  selected: viewState.selectionMode,
                  child: AppIconButton(
                    AppIcons.checklist,
                    tooltipKey: viewState.selectionMode
                        ? SalesUnitsKeys.finishSelection
                        : SalesUnitsKeys.selectRows,
                    variant: viewState.selectionMode
                        ? AppButtonVariant.primary
                        : AppButtonVariant.text,
                    onPressed: controller.toggleSelectionMode,
                  ),
                ),
                if (viewState.selectionMode && selectedCount > 0) ...[
                  SizedBox(width: context.ui.spacing.xs),
                  AppText.raw(
                    CatalogUiKeys.selectedCountWithHidden.tr(
                      context: context,
                      namedArgs: {
                        'count': selectedCount.toString(),
                        'hidden': hiddenSelectedCount.toString(),
                      },
                    ),
                    type: AppTextType.labelSmall,
                  ),
                ],
              ],
            )
          : null,
      filterControls: ProductSalesUnitsToolbarFilters.build(
        controller,
        variants,
        canViewCosts,
      ),
    );
  }
}
