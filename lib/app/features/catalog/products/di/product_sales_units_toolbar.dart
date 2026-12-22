import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_scan_keys.dart';
import 'package:flutter/material.dart';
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
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_labels.dart';

class ProductSalesUnitsToolbar extends StatefulWidget {
  const ProductSalesUnitsToolbar({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductSalesUnitsToolbar> createState() =>
      _ProductSalesUnitsToolbarState();
}

class _ProductSalesUnitsToolbarState extends State<ProductSalesUnitsToolbar> {
  late final TextEditingController _search;
  bool _scanOpen = false;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: widget.scope.salesUnitsViewController?.state.query.search ?? '',
    );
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
    return AnimatedBuilder(
      animation: Listenable.merge([
        controller,
        widget.scope.salesUnitsScanBuilder,
        widget.scope.previewRevision,
        widget.scope.salesUnitsTableController!,
      ]),
      builder: (context, _) => _toolbar(context, controller),
    );
  }

  Widget _toolbar(BuildContext context, SalesUnitsViewController controller) {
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
      SalesUnitsTab.print => true,
      SalesUnitsTab.quantity => false,
      SalesUnitsTab.summary => false,
    };
    final selectedCount = viewState.selectedRowKeys.length;
    final visibleKeys = widget.scope.salesUnitsTableController!
        .visibleRowKeysFor(viewState.activeTab);
    final hiddenSelectedCount = viewState.selectedRowKeys
        .difference(visibleKeys)
        .length;
    final sortOptions = ProductSalesUnitsToolbarSupport.sortOptions(
      viewState.activeTab,
      canViewCosts,
    );
    final scanBuilder = viewState.activeTab == SalesUnitsTab.barcode
        ? widget.scope.salesUnitsScanBuilder.value
        : null;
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
      searchPanel: _scanOpen && scanBuilder != null
          ? Builder(builder: scanBuilder)
          : null,
      searchSuffix: !canSelect && scanBuilder == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (scanBuilder != null)
                  AppIconButton(
                    _scanOpen ? AppIcons.close : AppIcons.scan,
                    tooltipKey: BarcodeScanKeys.scanToggle,
                    size: AppButtonSize.small,
                    onPressed: () => setState(() => _scanOpen = !_scanOpen),
                  ),
                if (canSelect) ...[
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
                      type: SalesUnitsTextStyles.secondary,
                    ),
                  ],
                ],
              ],
            ),
      filterControls: ProductSalesUnitsToolbarFilters.build(
        controller,
        SalesUnitsVariantLabels.colors(widget.scope),
        SalesUnitsVariantLabels.sizes(widget.scope),
        canViewCosts,
      ),
    );
  }
}
