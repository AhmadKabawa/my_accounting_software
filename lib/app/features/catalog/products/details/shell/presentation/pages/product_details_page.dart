import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_navigation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/use_cases/get_product_header_summary_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_block_frame.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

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
  late Future<Either<Failure, ProductHeaderSummary>> _summaryFuture;
  final Map<String, GlobalKey> _anchorKeys = {};
  String? _lastScheduledAnchor;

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
    _summaryFuture = _loadSummary();
  }

  Future<Either<Failure, ProductHeaderSummary>> _loadSummary() async {
    final result = await sl<GetProductHeaderSummaryUseCase>()(widget.productId);
    if (mounted) {
      result.fold<void>(
        (_) {},
        (summary) => _coordinator.setBaseline(summary.updatedAt),
      );
    }
    return result;
  }

  @override
  void dispose() {
    _coordinator.close();
    _events.close();
    _previewHub.close();
    super.dispose();
  }

  ProductDetailsLocation _location(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final location = ProductDetailsLocation.fromUri(uri);
    final rawTab = uri.queryParameters['tab'];
    final rawSection = uri.queryParameters['section'];
    final invalidTab = rawTab != null &&
        !ProductDetailsTab.values.any((value) => value.name == rawTab);
    final invalidSection = rawSection != null &&
        !ProductDetailsSection.values.any((value) => value.name == rawSection);
    if (invalidTab || invalidSection) return const ProductDetailsLocation();
    return location;
  }

  void _navigate(BuildContext context, ProductDetailsLocation location) {
    final uri = GoRouterState.of(context).uri;
    context.replace(uri.replace(queryParameters: location.toQuery()).toString());
  }

  ProductStage _stageFor(ProductDetailsLocation location) {
    if (location.tab == ProductDetailsTab.details) {
      return switch (location.section) {
        ProductDetailsSection.barcodes => ProductStage.salesUnits,
        ProductDetailsSection.images => ProductStage.visualContent,
        _ => ProductStage.identity,
      };
    }
    return switch (location.tab) {
      ProductDetailsTab.basic => ProductStage.identity,
      ProductDetailsTab.colors || ProductDetailsTab.sizes =>
        ProductStage.configuration,
      ProductDetailsTab.variants => ProductStage.salesUnits,
      ProductDetailsTab.details => ProductStage.identity,
      ProductDetailsTab.review => ProductStage.review,
    };
  }

  ProductDetailsLocation _locationForStage(ProductStage stage) => switch (stage) {
    ProductStage.identity => const ProductDetailsLocation(tab: ProductDetailsTab.basic),
    ProductStage.configuration => const ProductDetailsLocation(tab: ProductDetailsTab.colors),
    ProductStage.salesUnits => const ProductDetailsLocation(tab: ProductDetailsTab.variants),
    ProductStage.visualContent => const ProductDetailsLocation(
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.images,
    ),
    ProductStage.review => const ProductDetailsLocation(tab: ProductDetailsTab.review),
  };

  ProductStageGroup? _groupFor(ProductDetailsLocation location) {
    if (location.tab == ProductDetailsTab.basic) return ProductStageGroup.identity;
    return switch (location.section) {
      ProductDetailsSection.descriptive => ProductStageGroup.classification,
      ProductDetailsSection.attributes => ProductStageGroup.advanced,
      _ => null,
    };
  }

  Set<ProductStage> _dirtyStages() {
    final stages = <ProductStage>{};
    for (final key in _registry.dirtyKeys) {
      stages.add(switch (key) {
        ProductSectionKey.header ||
        ProductSectionKey.categories ||
        ProductSectionKey.genders ||
        ProductSectionKey.sizeGroups ||
        ProductSectionKey.descriptive ||
        ProductSectionKey.attributes => ProductStage.identity,
        ProductSectionKey.colors || ProductSectionKey.sizes =>
          ProductStage.configuration,
        ProductSectionKey.variants || ProductSectionKey.barcodes =>
          ProductStage.salesUnits,
        ProductSectionKey.productImages || ProductSectionKey.colorImages =>
          ProductStage.visualContent,
      });
    }
    return stages;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Either<Failure, ProductHeaderSummary>>(
    future: _summaryFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return _buildLoading(context);
      }
      final result = snapshot.data;
      if (result == null) return _buildError(context);
      return result.fold(
        (failure) => _buildFailure(context, failure),
        (summary) => _buildPage(context, summary),
      );
    },
  );

  Widget _buildLoading(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppSkeleton.line(),
            context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
            const AppSkeleton.block(),
            context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
            const AppSkeleton.block(),
            context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
            const AppSkeleton.block(),
          ],
        ),
      ),
    ),
  );

  Widget _buildFailure(BuildContext context, Failure failure) {
    if (failure is NotFoundFailure) {
      return _buildState(
        context,
        title: ProductDetailsShellKeys.notFoundTitle,
        description: ProductDetailsShellKeys.notFoundDescription,
        onBack: () => context.go(ProductsRoutes.products.path),
      );
    }
    if (failure is PermissionFailure || failure.statusCode == 403) {
      return _buildState(
        context,
        title: ProductDetailsShellKeys.permissionTitle,
        description: ProductDetailsShellKeys.permissionDescription,
        onBack: () => context.go(ProductsRoutes.products.path),
      );
    }
    return _buildError(context);
  }

  Widget _buildError(BuildContext context) => _buildState(
    context,
    title: ProductDetailsShellKeys.loadErrorTitle,
    description: ProductDetailsShellKeys.loadErrorDescription,
    onRetry: () => setState(() => _summaryFuture = _loadSummary()),
  );

  Widget _buildState(
    BuildContext context, {
    required AppKey title,
    required AppKey description,
    VoidCallback? onRetry,
    VoidCallback? onBack,
  }) => Scaffold(
    body: SafeArea(
      child: Center(
        child: AppEmptyState(
          icon: AppIcons.info,
          titleKey: title,
          descriptionKey: description,
          action: AppButton(
            onRetry == null ? ProductDetailsShellKeys.backToProducts : ProductDetailsShellKeys.retry,
            onPressed: onRetry ?? onBack,
          ),
        ),
      ),
    ),
  );

  Widget _buildPage(BuildContext context, ProductHeaderSummary summary) {
    final location = _location(context);
    final stage = _stageFor(location);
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
    _scheduleAnchor(location.anchor);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 1200;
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
                          AppBreadcrumbItem(
                            label: ProductDetailsShellKeys.catalogLabel,
                          ),
                          AppBreadcrumbItem(
                            label: ProductDetailsShellKeys.productsLabel,
                            onTap: () => context.go(ProductsRoutes.products.path),
                          ),
                          AppBreadcrumbItem.text(label: summary.name),
                        ],
                      ),
                      subtitle: _headerSummary(context, summary),
                      primaryAction: AppButton(
                        ProductDetailsShellKeys.reviewProduct,
                        onPressed: () => _navigate(
                          context,
                          const ProductDetailsLocation(tab: ProductDetailsTab.review),
                        ),
                        variant: AppButtonVariant.secondary,
                      ),
                    ),
                    BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
                      bloc: _coordinator,
                      builder: (context, _) => ProductDetailsStageNavigation(
                        selected: stage,
                        dirtyStages: _dirtyStages(),
                        onSelected: (value) => _navigate(
                          context,
                          _locationForStage(value),
                        ),
                      ),
                    ),
                    if (stage == ProductStage.identity)
                      ProductDetailsStageGroups(
                        selected: _groupFor(location),
                        blocks: sl<ProductBlockRegistry>().all.toList()
                          ..sort((left, right) {
                            final stageOrder = left.stage.index.compareTo(right.stage.index);
                            return stageOrder == 0
                                ? left.order.compareTo(right.order)
                                : stageOrder;
                          }),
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
                      child: isWide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ProductDetailsBlockList(
                                    blocks: blocks,
                                    scope: _scope,
                                    anchorKeys: _anchorKeys,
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
                            )
                          : Column(
                              children: [
                                Expanded(
                                  child: ProductDetailsBlockList(
                                    blocks: blocks,
                                    scope: _scope,
                                    anchorKeys: _anchorKeys,
                                  ),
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

  Widget _headerSummary(
    BuildContext context,
    ProductHeaderSummary summary,
  ) {
    final status = switch (summary.status) {
      'draft' => ProductDetailsShellKeys.statusDraft,
      'published' => ProductDetailsShellKeys.statusPublished,
      'archived' => ProductDetailsShellKeys.statusArchived,
      _ => ProductDetailsShellKeys.statusOther,
    };
    final tone = switch (summary.status) {
      'published' => AppBadgeTone.success,
      'archived' => AppBadgeTone.warning,
      _ => AppBadgeTone.neutral,
    };
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      children: [
        AppText.raw(summary.name, type: AppTextType.titleSmall),
        if (summary.modelCode != null && summary.modelCode!.isNotEmpty)
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(
              summary.modelCode!,
              type: AppTextType.codeMono,
            ),
          ),
        AppBadge(label: status, tone: tone),
        AppText.raw(
          summary.brandName ?? ProductDetailsShellKeys.noBrand.tr(context: context),
          type: AppTextType.bodySmall,
        ),
        AppText.raw(
          '${ProductDetailsShellKeys.variantsLabel.tr(context: context)}: ${summary.variantCount}',
          type: AppTextType.bodySmall,
        ),
      ],
    );
  }

  void _scheduleAnchor(String? anchor) {
    if (anchor == null || anchor.isEmpty || anchor == _lastScheduledAnchor) {
      return;
    }
    _lastScheduledAnchor = anchor;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _anchorKeys[anchor]?.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
          alignment: 0.08,
        );
      }
    });
  }
}

