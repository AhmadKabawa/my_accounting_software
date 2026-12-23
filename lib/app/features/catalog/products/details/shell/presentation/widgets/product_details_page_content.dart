import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_navigation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_configuration_navigation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_save_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_rollup_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/product_quick_setup_access.dart';

class ProductDetailsPageContent extends StatelessWidget {
  const ProductDetailsPageContent({
    super.key,
    required this.previewColumnBuilder,
    required this.summary,
    required this.location,
    required this.stage,
    required this.salesUnitsTabsBuilder,
    required this.blocks,
    required this.stageBlocks,
    required this.scope,
    required this.coordinator,
    required this.dirtyStages,
    required this.anchorKeys,
    required this.onNavigate,
    required this.locationForStage,
    required this.groupFor,
    required this.onSave,
    required this.onDiscard,
    required this.onReloadConflict,
    required this.onNavigateToIssue,
  });

  final ProductPreviewColumnBuilder previewColumnBuilder;
  final ProductHeaderSummary summary;
  final ProductDetailsLocation location;
  final ProductStage stage;
  final Widget Function() salesUnitsTabsBuilder;
  final List<ProductBlockSpec> blocks;
  final List<ProductBlockSpec> stageBlocks;
  final ProductDetailsScope scope;
  final ProductDraftCoordinatorCubit coordinator;
  final Set<ProductStage> dirtyStages;
  final Map<String, GlobalKey> anchorKeys;
  final ValueChanged<ProductDetailsLocation> onNavigate;
  final ProductDetailsLocation Function(ProductStage) locationForStage;
  final ProductStageGroup? Function(ProductDetailsLocation) groupFor;
  final VoidCallback onSave;
  final VoidCallback onDiscard;
  final Future<AppKey?> Function() onReloadConflict;
  final ValueChanged<ProductSectionKey> onNavigateToIssue;

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.ui.screen.isDesktop;
    final gutter = context.ui.spacing.lg;
    final stageNavigation =
        BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
          bloc: coordinator,
          builder: (context, _) => ProductDetailsStageNavigation(
            selected: stage,
            dirtyStages: dirtyStages,
            onSelected: (value) => onNavigate(locationForStage(value)),
            contentPadding: EdgeInsets.symmetric(horizontal: gutter),
          ),
        );
    final blockList = ProductDetailsBlockList(
      blocks: blocks,
      scope: scope,
      coordinator: coordinator,
      anchorKeys: anchorKeys,
      highlightedAnchor: location.anchor,
    );

    final salesUnitsTabs = stage == ProductStage.salesUnits
        ? salesUnitsTabsBuilder()
        : null;
    return Scaffold(
      bottomNavigationBar: ProductDetailsSaveBar(
        coordinator: coordinator,
        readOnly: scope.readOnly,
        onSave: onSave,
        onDiscard: onDiscard,
        onReloadConflict: onReloadConflict,
        onNavigateToIssue: onNavigateToIssue,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: constraints.maxWidth,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: context.ui.screen.maxContentWidth,
                ),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: gutter),
                      sliver: SliverToBoxAdapter(child: _header(context)),
                    ),
                    if (isDesktop)
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: ProductDetailsPinnedStageHeader(
                          height:
                              context.ui.size.height(AppComponentSize.hitArea) +
                              context.ui.spacing.md * 2,
                          horizontalPadding: gutter,
                          child: stageNavigation,
                        ),
                      )
                    else
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: context.ui.spacing.md,
                          ),
                          child: stageNavigation,
                        ),
                      ),
                    if (stage == ProductStage.configuration)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: gutter,
                            end: gutter,
                            top: context.ui.spacing.sm,
                          ),
                          child: ProductDetailsConfigurationNavigation(
                            selected: location.tab,
                            onSelected: (tab) =>
                                onNavigate(ProductDetailsLocation(tab: tab)),
                          ),
                        ),
                      ),
                    if (stage == ProductStage.salesUnits)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: gutter,
                            end: gutter,
                            top: context.ui.spacing.sm,
                          ),
                          child: salesUnitsTabs!,
                        ),
                      ),
                    if (stage == ProductStage.identity)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          context.ui.spacing.sm,
                          gutter,
                          context.ui.spacing.none,
                        ),
                        sliver: SliverToBoxAdapter(child: _groups()),
                      ),
                    if (stage != ProductStage.salesUnits)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          context.ui.spacing.md,
                          gutter,
                          gutter,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: isDesktop
                              ? _desktopBody(context, blockList)
                              : _mobileBody(context, blockList),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => AppPageHeader(
    titleKey: ProductDetailsShellKeys.pageTitle,
    breadcrumb: AppBreadcrumb(
      items: [
        AppBreadcrumbItem(label: ProductDetailsShellKeys.catalogLabel),
        AppBreadcrumbItem(
          label: ProductDetailsShellKeys.productsLabel,
          onTap: () => context.go(ProductsRoutes.products.path),
        ),
        AppBreadcrumbItem.text(label: summary.name),
      ],
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        ProductDetailsHeaderSummary(summary: summary),
        if (summary.status == 'draft' &&
            sl.isRegistered<AccessCubit>() &&
            canUseProductQuickSetup(sl<AccessCubit>()))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductWizardKeys.resumeQuickSetup,
              variant: AppButtonVariant.outlined,
              onPressed:
                  coordinator.state.dirtyCount != 0 ||
                      coordinator.state.status == SaveStatus.saving
                  ? null
                  : () => context.push(
                      ProductsRoutes.productQuickSetupPath(summary.id),
                    ),
            ),
          ),
        if (stage != ProductStage.salesUnits ||
            !ProductDetailsRollupHeader.belongsInTabHeader(location))
          ProductDetailsRollupHeader(scope: scope),
      ],
    ),
    primaryAction: AppButton(
      ProductDetailsShellKeys.reviewProduct,
      onPressed: () => onNavigate(
        const ProductDetailsLocation(tab: ProductDetailsTab.review),
      ),
      variant: AppButtonVariant.secondary,
    ),
  );

  Widget _groups() => ProductDetailsStageGroups(
    selected: groupFor(location),
    blocks: stageBlocks,
    onSelected: onNavigate,
  );

  Widget _desktopBody(BuildContext context, Widget blockList) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: blockList),
      SizedBox(width: context.ui.spacing.lg),
      SizedBox(
        width: context.ui.size.width(
          AppComponentSize.detailsPanelWidth,
          mode: ResponsiveMode.adaptiveOnly,
        ),
        child: ValueListenableBuilder<WidgetBuilder?>(
          valueListenable: scope.desktopSidePanel,
          builder: (context, panelBuilder, _) =>
              stage == ProductStage.salesUnits && panelBuilder != null
              ? panelBuilder(context)
              : previewColumnBuilder(isDesktop: true),
        ),
      ),
    ],
  );

  Widget _mobileBody(BuildContext context, Widget blockList) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [previewColumnBuilder(isDesktop: false), blockList],
  );
}
