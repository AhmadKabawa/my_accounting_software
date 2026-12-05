import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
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
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_save_bar.dart';

class ProductDetailsPageContent extends StatelessWidget {
  const ProductDetailsPageContent({
    super.key,
    required this.summary,
    required this.location,
    required this.stage,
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

  final ProductHeaderSummary summary;
  final ProductDetailsLocation location;
  final ProductStage stage;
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
    final isDesktop = ScreenEngine.isDesktop(context);
    final stageNavigation =
        BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
          bloc: coordinator,
          builder: (context, _) => ProductDetailsStageNavigation(
            selected: stage,
            dirtyStages: dirtyStages,
            onSelected: (value) => onNavigate(locationForStage(value)),
          ),
        );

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
          builder: (context, constraints) {
            final content = ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: ScreenEngine.maxContentWidth(context),
              ),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: context.ui.padding.all(AppSpacing.lg),
                    sliver: SliverToBoxAdapter(
                      child: AppPageHeader(
                        titleKey: ProductDetailsShellKeys.pageTitle,
                        breadcrumb: AppBreadcrumb(
                          items: [
                            AppBreadcrumbItem(
                              label: ProductDetailsShellKeys.catalogLabel,
                            ),
                            AppBreadcrumbItem(
                              label: ProductDetailsShellKeys.productsLabel,
                              onTap: () =>
                                  context.go(ProductsRoutes.products.path),
                            ),
                            AppBreadcrumbItem.text(label: summary.name),
                          ],
                        ),
                        subtitle: ProductDetailsHeaderSummary(summary: summary),
                        primaryAction: AppButton(
                          ProductDetailsShellKeys.reviewProduct,
                          onPressed: () => onNavigate(
                            const ProductDetailsLocation(
                              tab: ProductDetailsTab.review,
                            ),
                          ),
                          variant: AppButtonVariant.secondary,
                        ),
                      ),
                    ),
                  ),
                  if (isDesktop)
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: ProductDetailsPinnedStageHeader(
                        height:
                            context.ui.size.height(AppComponentSize.hitArea) +
                            context.ui.spacing.xl,
                        child: stageNavigation,
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: context.ui.spacing.md,
                          horizontal: context.ui.spacing.lg,
                        ),
                        child: stageNavigation,
                      ),
                    ),
                  if (stage == ProductStage.configuration)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: context.ui.spacing.sm,
                          left: context.ui.spacing.lg,
                          right: context.ui.spacing.lg,
                        ),
                        child: ProductDetailsConfigurationNavigation(
                          selected: location.tab,
                          onSelected: (tab) => onNavigate(
                            ProductDetailsLocation(tab: tab),
                          ),
                        ),
                      ),
                    ),
                  if (stage == ProductStage.identity)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: context.ui.spacing.sm,
                          left: context.ui.spacing.lg,
                          right: context.ui.spacing.lg,
                        ),
                        child: ProductDetailsStageGroups(
                          selected: groupFor(location),
                          blocks: stageBlocks,
                          onSelected: (section, anchor) => onNavigate(
                            ProductDetailsLocation(
                              tab: section == null
                                  ? ProductDetailsTab.basic
                                  : ProductDetailsTab.details,
                              section: section,
                              anchor: anchor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (isDesktop)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          context.ui.spacing.lg,
                          context.ui.spacing.md,
                          context.ui.spacing.lg,
                          context.ui.spacing.lg,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ProductDetailsBlockList(
                                blocks: blocks,
                                scope: scope,
                                anchorKeys: anchorKeys,
                              ),
                            ),
                            SizedBox(width: context.ui.spacing.lg),
                            SizedBox(
                              width: context.ui.size.width(
                                AppComponentSize.detailsPanelWidth,
                                mode: ResponsiveMode.adaptiveOnly,
                              ),
                              child: const ProductDetailsPreviewPlaceholder(),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          context.ui.spacing.lg,
                          context.ui.spacing.md,
                          context.ui.spacing.lg,
                          context.ui.spacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ProductDetailsBlockList(
                              blocks: blocks,
                              scope: scope,
                              anchorKeys: anchorKeys,
                            ),
                            SizedBox(
                              height: context.ui.size.height(
                                AppComponentSize.cardHeight,
                              ),
                              child: const ProductDetailsPreviewPlaceholder(),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(width: constraints.maxWidth, child: content),
            );
          },
        ),
      ),
    );
  }
}
