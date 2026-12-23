import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_details_blocks_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_runtime.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_navigation_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_rollup_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_navigation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_sales_units_body_layout.dart';

class ProductDetailsPageBody extends StatelessWidget {
  const ProductDetailsPageBody({
    super.key,
    required this.summary,
    required this.previewScopeBuilder,
    required this.previewColumnBuilder,
    required this.location,
    required this.stage,
    required this.blocks,
    required this.stageBlocks,
    required this.scope,
    required this.coordinator,
    required this.runtime,
    required this.anchorKeys,
    required this.onNavigate,
    required this.onSave,
    required this.onDiscard,
    required this.onReloadConflict,
    required this.onNavigateToIssue,
  });

  final ProductHeaderSummary summary;
  final ProductPreviewScopeBuilder previewScopeBuilder;
  final ProductPreviewColumnBuilder previewColumnBuilder;
  final ProductDetailsLocation location;
  final ProductStage stage;
  final List<ProductBlockSpec> blocks;
  final List<ProductBlockSpec> stageBlocks;
  final ProductDetailsScope scope;
  final ProductDraftCoordinatorCubit coordinator;
  final ProductDetailsRuntime runtime;
  final Map<String, GlobalKey> anchorKeys;
  final ValueChanged<ProductDetailsLocation> onNavigate;
  final VoidCallback onSave;
  final VoidCallback onDiscard;
  final Future<AppKey?> Function() onReloadConflict;
  final ValueChanged<ProductSectionKey> onNavigateToIssue;

  static Widget buildSalesUnitsTabs({
    required ProductDetailsLocation selected,
    required ValueChanged<ProductDetailsLocation> onNavigate,
    required Widget toolbar,
    required Widget summaryContent,
    required Widget variantsContent,
    required Widget priceContent,
    required Widget barcodeContent,
    required Widget quantityContent,
    required Widget printContent,
    Widget? measuresHeader,
    bool variantsDirty = false,
    bool barcodesDirty = false,
    bool hasUnsavedDrafts = false,
  }) {
    final tabs = SalesUnitsTab.values;
    final activeTab = ProductDetailsSalesTabsMapper.tabFromLocation(selected);
    return AppTabs(
      selectedIndex: tabs.indexOf(activeTab),
      sizeToActiveTab: false,
      // The summary is not a list, so search and filters do not apply to it.
      header: Builder(
        builder: (context) => Padding(
          padding: EdgeInsets.symmetric(vertical: context.ui.spacing.sm),
          child: activeTab == SalesUnitsTab.summary
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: context.ui.spacing.sm,
                  children: [?measuresHeader, toolbar],
                ),
        ),
      ),
      onChanged: (index) =>
          onNavigate(ProductDetailsSalesTabsMapper.locationForTab(tabs[index])),
      tabs: [
        for (final tab in tabs)
          AppTab(
            dirty: switch (tab) {
              SalesUnitsTab.variants => variantsDirty || hasUnsavedDrafts,
              SalesUnitsTab.barcode => barcodesDirty,
              SalesUnitsTab.summary ||
              SalesUnitsTab.price ||
              SalesUnitsTab.print ||
              SalesUnitsTab.quantity => false,
            },
            label: switch (tab) {
              SalesUnitsTab.summary => SalesUnitsKeys.tabSummary,
              SalesUnitsTab.variants => SalesUnitsKeys.tabVariants,
              SalesUnitsTab.price => SalesUnitsKeys.tabPrice,
              SalesUnitsTab.barcode => SalesUnitsKeys.tabBarcode,
              SalesUnitsTab.quantity => SalesUnitsKeys.tabQuantity,
              SalesUnitsTab.print => PrintTemplateKeys.tab,
            },
            child: switch (tab) {
              SalesUnitsTab.summary => summaryContent,
              SalesUnitsTab.variants => variantsContent,
              SalesUnitsTab.price => priceContent,
              SalesUnitsTab.barcode => barcodeContent,
              SalesUnitsTab.quantity => quantityContent,
              SalesUnitsTab.print => printContent,
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<
      ProductDraftCoordinatorCubit,
      ProductDraftCoordinatorState
    >(
      bloc: coordinator,
      builder: (context, _) => previewScopeBuilder(
        key: ObjectKey(runtime),
        productName: summary.name,
        productStatusValue: summary.status,
        modelCode: summary.modelCode,
        brandName: summary.brandName,
        fallbackVariantCount: summary.variantCount,
        primaryImagePath: summary.primaryImagePath,
        primaryImageIsPrimary: summary.primaryImageIsPrimary,
        snapshots: runtime.previewSnapshots,
        hub: runtime.previewHub,
        child: BlocProvider.value(
          value: coordinator,
          child: ProductDetailsPageContent(
            previewColumnBuilder: previewColumnBuilder,
            summary: summary,
            location: location,
            stage: stage,
            salesUnitsTabsBuilder: () {
              List<ProductBlockSpec> blocksForSalesTab(
                ProductDetailsTab tab, {
                ProductDetailsSection? section,
              }) =>
                  stageBlocks
                      .where(
                        (block) =>
                            block.stage == ProductStage.salesUnits &&
                            block.tab == tab &&
                            block.subTab == null &&
                            (section == null
                                ? block.section == null
                                : block.section == section),
                      )
                      .toList()
                    ..sort((left, right) => left.order.compareTo(right.order));

              Widget blockListForSalesTab(
                ProductDetailsTab tab, {
                ProductDetailsSection? section,
              }) => ProductDetailsBlockList(
                blocks: blocksForSalesTab(tab, section: section),
                scope: scope,
                coordinator: coordinator,
                anchorKeys: anchorKeys,
                highlightedAnchor: location.anchor,
              );

              return ProductSalesUnitsBodyLayout(
                tabs: buildSalesUnitsTabs(
                  selected: location,
                  // Keep the active side-panel state while switching tabs.
                  onNavigate: (next) {
                    onNavigate(next);
                  },
                  toolbar: buildProductSalesUnitsToolbarBlock(scope),
                  measuresHeader:
                      ProductDetailsRollupHeader.belongsInTabHeader(location)
                      ? ProductDetailsRollupHeader(scope: scope)
                      : null,
                  summaryContent: buildProductSalesUnitsSummaryBlock(scope),
                  variantsContent: blockListForSalesTab(
                    ProductDetailsTab.variants,
                  ),
                  priceContent: blockListForSalesTab(ProductDetailsTab.pricing),
                  barcodeContent: blockListForSalesTab(
                    ProductDetailsTab.details,
                    section: ProductDetailsSection.barcodes,
                  ),
                  quantityContent: buildProductQuantitySalesUnitsBlock(scope),
                  printContent: buildProductPrintBlock(scope),
                  variantsDirty: scope.registry.dirtyKeys.contains(
                    ProductSectionKey.variants,
                  ),
                  barcodesDirty: scope.registry.dirtyKeys.contains(
                    ProductSectionKey.barcodes,
                  ),
                  hasUnsavedDrafts:
                      scope
                          .latestPreviewSlice<VariantsPreviewSlice>()
                          ?.values
                          .any((row) => row['id'] == null) ??
                      false,
                ),
                scope: scope,
                previewColumnBuilder: previewColumnBuilder,
              );
            },
            blocks: blocks,
            stageBlocks: stageBlocks,
            scope: scope,
            coordinator: coordinator,
            dirtyStages: ProductDetailsNavigationMapper.dirtyStages(
              scope.registry,
            ),
            anchorKeys: anchorKeys,
            onNavigate: onNavigate,
            locationForStage: ProductDetailsNavigationMapper.locationForStage,
            groupFor: (value) =>
                ProductDetailsNavigationMapper.groupFor(value, stageBlocks),
            onSave: onSave,
            onDiscard: onDiscard,
            onReloadConflict: onReloadConflict,
            onNavigateToIssue: onNavigateToIssue,
          ),
        ),
      ),
    );
  }
}
