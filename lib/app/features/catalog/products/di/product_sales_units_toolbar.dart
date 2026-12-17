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
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_labels.dart';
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
        animation: Listenable.merge([controller, widget.scope.salesUnitsTableController!, widget.scope.salesUnitsPrimaryActionsRevision]),
        builder: (context, _) => _toolbar(context, controller, null),
      );
    }
    return BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
      bloc: variants,
      builder: (context, state) => AnimatedBuilder(
        animation: Listenable.merge([controller, widget.scope.salesUnitsTableController!, widget.scope.salesUnitsPrimaryActionsRevision]),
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
    final sortOptions = ProductSalesUnitsToolbarSupport.sortOptions(viewState.activeTab, canViewCosts);
    final canSelect = switch (viewState.activeTab) {
      SalesUnitsTab.variants || SalesUnitsTab.barcode => canManageCatalog,
      SalesUnitsTab.price =>
        (canManagePricing && !widget.scope.readOnly) || widget.scope.canManage,
      // The selection is shared by all list tabs, quantity included.
      SalesUnitsTab.quantity => canManageCatalog || canManagePricing,
      SalesUnitsTab.summary => false,
    };
    final panelOpener = widget.scope.salesUnitsPanelOpeners[viewState.activeTab];
    final primaryLabel = switch (viewState.activeTab) {
      SalesUnitsTab.price => SalesUnitsShellKeys.primaryPricing.tr(context: context),
      SalesUnitsTab.barcode => SalesUnitsShellKeys.primaryGenerate.tr(
          context: context,
          namedArgs: {'count': viewState.selectedRowKeys.length.toString()},
        ),
      SalesUnitsTab.quantity => SalesUnitsShellKeys.primaryLabels.tr(context: context),
      SalesUnitsTab.summary => SalesUnitsShellKeys.primarySummary.tr(context: context),
      SalesUnitsTab.variants => SalesUnitsShellKeys.primaryAdd.tr(context: context),
    };
    final panelAction = switch (viewState.activeTab) {
      SalesUnitsTab.price => SalesUnitsAction.price,
      SalesUnitsTab.barcode => SalesUnitsAction.generateBarcode,
      SalesUnitsTab.quantity => SalesUnitsAction.labels,
      SalesUnitsTab.summary || SalesUnitsTab.variants => null,
    };
    final canOpenPanel = switch (viewState.activeTab) {
      SalesUnitsTab.summary => false,
      SalesUnitsTab.variants => canManageCatalog,
      SalesUnitsTab.price => canManagePricing || canManageCatalog,
      SalesUnitsTab.barcode => canManageCatalog,
      SalesUnitsTab.quantity => canManageCatalog || canManagePricing,
    };
    final selectedCount = viewState.selectedRowKeys.length;
    final visibleKeys = widget.scope.salesUnitsTableController!
        .visibleRowKeysFor(viewState.activeTab);
    final hiddenSelectedCount = viewState.selectedRowKeys.difference(visibleKeys).length;
    final actions = <Widget>[
      ValueListenableBuilder<bool>(
        valueListenable: widget.scope.salesUnitsPreviewOpen,
        builder: (context, open, _) => AppIconButton(
          open ? AppIcons.visibilityOff : AppIcons.visibility,
          tooltipKey:
              open ? SalesUnitsKeys.hidePreview : SalesUnitsKeys.showPreview,
          onPressed: () => widget.scope.salesUnitsPreviewOpen.value = !open,
        ),
      ),
      Tooltip(
        message: panelOpener == null
            ? SalesUnitsKeys.controlUnavailable.tr(context: context)
            : primaryLabel,
        child: AppButton.raw(
          primaryLabel,
          onPressed: canOpenPanel && panelOpener != null
              ? () => panelOpener(panelAction)
              : null,
          size: AppButtonSize.small,
        ),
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
