import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/use_cases/get_product_header_summary_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_states.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  late ProductDraftRegistry _registry;
  late ProductDetailsEvents _events;
  late ProductPreviewHub _previewHub;
  late ProductDetailsScope _scope;
  late ProductDraftCoordinatorCubit _coordinator;
  late Future<Either<Failure, ProductHeaderSummary>> _summaryFuture;
  final Map<String, GlobalKey> _anchorKeys = {};
  String? _lastScheduledAnchor;
  UnsavedChangesGuard? _guard;
  int? _guardBranchIndex;
  StreamSubscription<ProductDraftCoordinatorState>? _coordinatorSubscription;
  bool _confirmingLeave = false;

  @override
  void initState() {
    super.initState();
    _initializeRuntime();
    _summaryFuture = _loadSummary();
  }

  void _initializeRuntime() {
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
    _coordinatorSubscription = _coordinator.stream.listen((_) {
      _syncGuardRegistration();
    });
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = UnsavedChangesGuardScope.maybeOf(context);
    if (scope == null) {
      _guard?.unregister(this);
      _guard = null;
      _guardBranchIndex = null;
      return;
    }
    if (!identical(_guard, scope.guard)) {
      _guard?.unregister(this);
      _guard = scope.guard;
      _guardBranchIndex = scope.activeBranchIndex;
    } else {
      _guardBranchIndex ??= scope.activeBranchIndex;
    }
    _syncGuardRegistration();
  }

  void _syncGuardRegistration() {
    final guard = _guard;
    final branchIndex = _guardBranchIndex;
    if (guard == null || branchIndex == null) return;
    guard.updateForm(
      key: this,
      branchIndex: branchIndex,
      dirty: _registry.dirtyKeys.isNotEmpty,
      confirm: _confirmLeave,
      discard: _discardForGuard,
    );
  }

  Future<bool> _confirmLeave() async {
    if (_registry.dirtyKeys.isEmpty) return true;
    if (_confirmingLeave || !mounted) return false;
    _confirmingLeave = true;
    try {
      return await showConfirmDialog(
        context,
        titleKey: ProductDetailsShellKeys.pageTitle,
        messageKey: ProductDetailsShellKeys.leaveWithUnsavedChanges,
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: ProductDetailsShellKeys.discardAndLeave,
      );
    } finally {
      _confirmingLeave = false;
    }
  }

  void _discardForGuard() {
    if (_registry.dirtyKeys.isEmpty || _coordinator.isClosed) return;
    _coordinator.discard();
  }

  Future<AppKey?> _reloadAfterConflict() async {
    try {
      final result = await sl<GetProductHeaderSummaryUseCase>()(
        widget.productId,
      );
      if (!mounted) return ProductDetailsShellKeys.loadErrorDescription;
      return result.fold(
        (failure) => failure.messageKey,
        (summary) {
          final previousCoordinator = _coordinator;
          final previousEvents = _events;
          final previousPreviewHub = _previewHub;
          final previousSubscription = _coordinatorSubscription;

          unawaited(previousSubscription?.cancel() ?? Future<void>.value());
          setState(() {
            _anchorKeys.clear();
            _lastScheduledAnchor = null;
            _initializeRuntime();
            _coordinator.setBaseline(summary.updatedAt);
            _summaryFuture = Future.value(Right(summary));
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            unawaited(previousCoordinator.close());
            unawaited(previousEvents.close());
            unawaited(previousPreviewHub.close());
          });
          return null;
        },
      );
    } catch (_) {
      return ProductDetailsShellKeys.loadErrorDescription;
    }
  }

  ProductDetailsLocation _locationForIssue(ProductSectionKey key) => switch (key) {
    ProductSectionKey.header ||
    ProductSectionKey.categories ||
    ProductSectionKey.genders => const ProductDetailsLocation(),
    ProductSectionKey.sizeGroups || ProductSectionKey.sizes =>
      const ProductDetailsLocation(tab: ProductDetailsTab.sizes),
    ProductSectionKey.colors =>
      const ProductDetailsLocation(tab: ProductDetailsTab.colors),
    ProductSectionKey.descriptive => const ProductDetailsLocation(
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.descriptive,
    ),
    ProductSectionKey.attributes => const ProductDetailsLocation(
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.attributes,
    ),
    ProductSectionKey.variants =>
      const ProductDetailsLocation(tab: ProductDetailsTab.variants),
    ProductSectionKey.barcodes => const ProductDetailsLocation(
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.barcodes,
    ),
    ProductSectionKey.productImages || ProductSectionKey.colorImages =>
      const ProductDetailsLocation(
        tab: ProductDetailsTab.details,
        section: ProductDetailsSection.images,
      ),
  };

  @override
  void dispose() {
    _guard?.unregister(this);
    _coordinatorSubscription?.cancel();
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
    final invalidTab =
        rawTab != null &&
        !ProductDetailsTab.values.any((value) => value.name == rawTab);
    final invalidSection =
        rawSection != null &&
        !ProductDetailsSection.values.any((value) => value.name == rawSection);
    if (invalidTab || invalidSection) return const ProductDetailsLocation();
    return location;
  }

  void _navigate(BuildContext context, ProductDetailsLocation location) {
    final uri = GoRouterState.of(context).uri;
    context.replace(
      uri.replace(queryParameters: location.toQuery()).toString(),
    );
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
      ProductDetailsTab.colors ||
      ProductDetailsTab.sizes => ProductStage.configuration,
      ProductDetailsTab.variants => ProductStage.salesUnits,
      ProductDetailsTab.details => ProductStage.identity,
      ProductDetailsTab.review => ProductStage.review,
    };
  }

  ProductDetailsLocation _locationForStage(ProductStage stage) =>
      switch (stage) {
        ProductStage.identity => const ProductDetailsLocation(
          tab: ProductDetailsTab.basic,
        ),
        ProductStage.configuration => const ProductDetailsLocation(
          tab: ProductDetailsTab.colors,
        ),
        ProductStage.salesUnits => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
        ),
        ProductStage.visualContent => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.images,
        ),
        ProductStage.review => const ProductDetailsLocation(
          tab: ProductDetailsTab.review,
        ),
      };

  ProductStageGroup? _groupFor(ProductDetailsLocation location) {
    if (location.tab == ProductDetailsTab.basic)
      return ProductStageGroup.identity;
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
        ProductSectionKey.colors ||
        ProductSectionKey.sizes => ProductStage.configuration,
        ProductSectionKey.variants ||
        ProductSectionKey.barcodes => ProductStage.salesUnits,
        ProductSectionKey.productImages ||
        ProductSectionKey.colorImages => ProductStage.visualContent,
      });
    }
    return stages;
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, ProductHeaderSummary>>(
        future: _summaryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const ProductDetailsLoadingView();
          }
          final result = snapshot.data;
          if (result == null) {
            return ProductDetailsFailureView(
              onRetry: () => setState(() => _summaryFuture = _loadSummary()),
              onBack: () => context.go(ProductsRoutes.products.path),
            );
          }
          return result.fold(
            (failure) => ProductDetailsFailureView(
              failure: failure,
              onRetry: () => setState(() => _summaryFuture = _loadSummary()),
              onBack: () => context.go(ProductsRoutes.products.path),
            ),
            (summary) => _buildPage(context, summary),
          );
        },
      );

  Widget _buildPage(BuildContext context, ProductHeaderSummary summary) {
    final location = _location(context);
    final stage = _stageFor(location);
    final stageBlocks = sl<ProductBlockRegistry>().all.toList()
      ..sort((left, right) {
        final stageOrder = left.stage.index.compareTo(right.stage.index);
        return stageOrder == 0 ? left.order.compareTo(right.order) : stageOrder;
      });
    final tabBlocks = stageBlocks
        .where((block) => block.tab == location.tab)
        .toList();
    final blocks = location.section == null
        ? tabBlocks
        : tabBlocks
              .where((block) => block.section == location.section)
              .toList();
    _scheduleAnchor(location.anchor);

    return BlocBuilder<ProductDraftCoordinatorCubit,
        ProductDraftCoordinatorState>(
      bloc: _coordinator,
      builder: (context, _) => ProductDetailsPageContent(
        summary: summary,
        location: location,
        stage: stage,
        blocks: blocks,
        stageBlocks: stageBlocks,
        scope: _scope,
        coordinator: _coordinator,
        dirtyStages: _dirtyStages(),
        anchorKeys: _anchorKeys,
        onNavigate: (value) => _navigate(context, value),
        locationForStage: _locationForStage,
        groupFor: _groupFor,
        onSave: _coordinator.save,
        onDiscard: _coordinator.discard,
        onReloadConflict: _reloadAfterConflict,
        onNavigateToIssue: (key) => _navigate(context, _locationForIssue(key)),
      ),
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
