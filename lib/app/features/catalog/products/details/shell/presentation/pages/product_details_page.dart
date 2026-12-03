import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_block_frame.dart';

class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  late final ProductDraftRegistry _registry;
  late final ProductDetailsEvents _events;
  late final ProductPreviewHub _previewHub;
  late final ProductDetailsScope _scope;
  late final ProductDraftCoordinatorCubit _coordinator;

  @override
  void initState() {
    super.initState();
    _registry = ProductDraftRegistry();
    _events = ProductDetailsEvents();
    _previewHub = ProductPreviewHub();
    _scope = ProductDetailsScope.fromAccess(
      productId: widget.productId,
      accessCubit: sl<AccessCubit>(),
      registry: _registry,
    );
    _coordinator = ProductDraftCoordinatorCubit(
      productId: widget.productId,
      saveProductDefinition: sl<SaveProductDefinitionUseCase>(),
      registry: _registry,
      events: _events,
      cleanupStoragePaths: sl<ProductStorageCleanup>().deletePaths,
    );
  }

  @override
  void dispose() {
    _coordinator.close();
    _events.close();
    _previewHub.close();
    super.dispose();
  }

  ProductDetailsLocation _location(BuildContext context) =>
      ProductDetailsLocation.fromUri(GoRouterState.of(context).uri);

  void _navigate(BuildContext context, ProductDetailsLocation location) {
    final uri = GoRouterState.of(context).uri;
    final next = uri.replace(queryParameters: location.toQuery());
    context.go(next.toString());
  }

  ProductStage _stageFor(ProductDetailsLocation location) =>
      switch (location.tab) {
        ProductDetailsTab.basic => ProductStage.identity,
        ProductDetailsTab.colors || ProductDetailsTab.sizes =>
          ProductStage.configuration,
        ProductDetailsTab.variants => ProductStage.salesUnits,
        ProductDetailsTab.details => ProductStage.identity,
        ProductDetailsTab.review => ProductStage.review,
      };

  ProductDetailsTab _tabFor(ProductStage stage) => switch (stage) {
    ProductStage.identity => ProductDetailsTab.basic,
    ProductStage.configuration => ProductDetailsTab.colors,
    ProductStage.salesUnits => ProductDetailsTab.variants,
    ProductStage.visualContent => ProductDetailsTab.details,
    ProductStage.review => ProductDetailsTab.review,
  };

  @override
  Widget build(BuildContext context) {
    final location = _location(context);
    final stage = _stageFor(location);
    final isDesktop = ScreenEngine.isDesktop(context);
    final allBlocks = sl<ProductBlockRegistry>().all
        .where((block) => block.tab == location.tab)
        .toList()
      ..sort((a, b) {
        final stageOrder = a.stage.index.compareTo(b.stage.index);
        return stageOrder == 0 ? a.order.compareTo(b.order) : stageOrder;
      });
    final blocks = location.section == null
        ? allBlocks
        : allBlocks.where((block) => block.section == location.section).toList();

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final content = ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: ScreenEngine.maxContentWidth(context),
              ),
              child: Padding(
                padding: context.ui.padding.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppPageHeader(
                      titleKey: ProductDetailsShellKeys.pageTitle,
                      breadcrumb: AppBreadcrumb(
                        items: [
                          AppBreadcrumbItem(label: ProductDetailsShellKeys.catalogLabel),
                          AppBreadcrumbItem(label: ProductDetailsShellKeys.productsLabel),
                          AppBreadcrumbItem.text(label: widget.productId.toString()),
                        ],
                      ),
                      subtitle: Row(
                        children: [
                          AppText(ProductDetailsShellKeys.productNumber, type: AppTextType.bodySmall),
                          SizedBox(width: context.ui.spacing.xs),
                          AppText.raw(widget.productId.toString(), type: AppTextType.bodySmall),
                        ],
                      ),
                    ),
                    _ProductStageNavigation(
                      selected: stage,
                      onSelected: (value) => _navigate(
                        context,
                        ProductDetailsLocation(tab: _tabFor(value)),
                      ),
                    ),
                    if (stage == ProductStage.identity)
                      _ProductStageGroups(
                        selected: location.section,
                        onSelected: (section, anchor) => _navigate(
                          context,
                          ProductDetailsLocation(
                            tab: section == null
                                ? ProductDetailsTab.basic
                                : ProductDetailsTab.details,
                            section: section,
                            anchor: anchor,
                          ),
                        ),
                      ),
                    SizedBox(height: context.ui.spacing.md),
                    Expanded(
                      child: isDesktop
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _BlockList(
                                    blocks: blocks,
                                    scope: _scope,
                                  ),
                                ),
                                SizedBox(
                                  width: context.ui.spacing.lg,
                                ),
                                SizedBox(
                                  width: context.ui.size.width(
                                    AppComponentSize.detailsPanelWidth,
                                    mode: ResponsiveMode.adaptiveOnly,
                                  ),
                                  child: const _PreviewPlaceholder(),
                                ),
                              ],
                            )
                          : _BlockList(blocks: blocks, scope: _scope),
                    ),
                  ],
                ),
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

class _BlockList extends StatelessWidget {
  const _BlockList({required this.blocks, required this.scope});

  final List<ProductBlockSpec> blocks;
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      for (final block in blocks)
        ProductBlockFrame(
          spec: block,
          readOnly: scope.readOnly,
          child: block.builder(context, scope),
        ),
    ],
  );
}

class _ProductStageNavigation extends StatelessWidget {
  const _ProductStageNavigation({
    required this.selected,
    required this.onSelected,
  });

  final ProductStage selected;
  final ValueChanged<ProductStage> onSelected;

  @override
  Widget build(BuildContext context) {
    final stages = ProductDetailsShellKeys.stageKeys;
    final columns = ScreenEngine.isMobile(context) ? 2 : 5;
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: context.ui.spacing.sm,
      crossAxisSpacing: context.ui.spacing.sm,
      childAspectRatio: 3.8,
      children: [
        for (final stage in ProductStage.values)
          stage == selected
              ? FilledButton(
                  onPressed: () => onSelected(stage),
                  child: AppText(stages[stage.index], type: AppTextType.labelLarge),
                )
              : OutlinedButton(
            onPressed: () => onSelected(stage),
            child: AppText(
              stages[stage.index],
              type: AppTextType.labelLarge,
            ),
          ),
      ],
    );
  }
}

class _ProductStageGroups extends StatelessWidget {
  const _ProductStageGroups({required this.selected, required this.onSelected});

  final ProductDetailsSection? selected;
  final void Function(ProductDetailsSection? section, String anchor) onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final entry in [
          (null, 'identity', 'block-01-1'),
          (ProductDetailsSection.descriptive, 'classification', 'block-01-3'),
          (ProductDetailsSection.attributes, 'advanced', 'block-01-6'),
        ])
          Padding(
            padding: context.ui.padding.directional(end: AppSpacing.sm),
            child: ChoiceChip(
              label: AppText(
                entry.$2 == 'identity'
                    ? ProductDetailsShellKeys.identityGroup
                    : entry.$2 == 'classification'
                    ? ProductDetailsShellKeys.classificationGroup
                    : ProductDetailsShellKeys.advancedGroup,
              ),
              selected: selected == entry.$1,
              onSelected: (_) => onSelected(entry.$1, entry.$3),
            ),
          ),
      ],
    ),
  );
}

class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder();

  @override
  Widget build(BuildContext context) => const Center(
    child: AppText(ProductDetailsShellKeys.previewPending),
  );
}
