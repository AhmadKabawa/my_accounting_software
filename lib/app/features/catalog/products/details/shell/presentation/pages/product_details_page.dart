import 'dart:async';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/cubit/product_attributes_section.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_preview_preloaders.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_body.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_navigation_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_anchor_scheduler.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_unsaved_changes_handler.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_runtime.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_dirty_tracker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_status_sync.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_states.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({
    super.key,
    required this.productId,
    required this.previewScopeBuilder,
    required this.previewColumnBuilder,
  });
  final int productId;
  final ProductPreviewScopeBuilder previewScopeBuilder;
  final ProductPreviewColumnBuilder previewColumnBuilder;
  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}
class _ProductDetailsPageState extends State<ProductDetailsPage> {
  late ProductDetailsRuntime _runtime;
  ProductDraftRegistry get _registry => _runtime.registry;
  ProductDetailsScope get _scope => _runtime.scope;
  ProductDraftCoordinatorCubit get _coordinator => _runtime.coordinator;
  late Future<Either<Failure, ProductHeaderSummary>> _summaryFuture;
  final Map<String, GlobalKey> _anchorKeys = {};
  final ProductDetailsAnchorScheduler _anchorScheduler =
      ProductDetailsAnchorScheduler();
  UnsavedChangesGuard? _guard;
  int? _guardBranchIndex;
  StreamSubscription<ProductDraftCoordinatorState>? _coordinatorSubscription;
  late ProductDetailsStatusSync _statusSync;
  late ProductDetailsDirtyTracker _dirtyTracker;
  late final ProductDetailsUnsavedChangesHandler _unsavedChangesHandler;
  @override
  void initState() {
    super.initState();
    _initializeRuntime();
    ProductDetailsPreviewPreloaders.preload(
      _scope,
      _runtime.previewSnapshots,
    );
    _unsavedChangesHandler = ProductDetailsUnsavedChangesHandler(
      context: () => context,
      hasUnsavedChanges: () => _registry.dirtyKeys.isNotEmpty,
      discard: () {
        if (!_coordinator.isClosed) _coordinator.discard();
      },
    );
    _summaryFuture = _statusSync.loadSummary();
  }

  Future<int?> _countAttributeValuesToDelete(
    int currentTypeId,
    int nextTypeId,
  ) async {
    final header = _registry.section(ProductSectionKey.header);
    final resolvedCurrentTypeId = header is ProductHeaderSection
        ? header.state.productTypeId
        : currentTypeId;
    final attributes = _scope.ensure(
      ProductSectionKey.attributes,
      () => ProductAttributesSection(
        productId: widget.productId,
        api: sl<IApiClient>(),
      ),
    ) as ProductAttributesSection;
    if (resolvedCurrentTypeId > 0 &&
        (attributes.productTypeId != resolvedCurrentTypeId ||
            attributes.loading ||
            attributes.failed)) {
      await attributes.load(resolvedCurrentTypeId);
    }
    if (!mounted || attributes.failed) return null;
    return attributes.countValuesRemovedByTypeChange(nextTypeId);
  }

  void _initializeRuntime() {
    _runtime = ProductDetailsRuntime(
      productId: widget.productId,
      accessCubit: sl<AccessCubit>(),
      saveProductDefinition: sl<SaveProductDefinitionUseCase>(),
      cleanupStoragePaths: sl<ProductStorageCleanup>().deletePaths,
    );
    _scope.countAttributeValuesToDelete = _countAttributeValuesToDelete;
    _coordinatorSubscription = _coordinator.stream.listen((_) {
      _syncGuardRegistration();
    });
    _statusSync = ProductDetailsStatusSync(
      runtime: _runtime,
      productId: widget.productId,
      coordinator: _coordinator,
      isMounted: () => mounted,
      onUpdated: (summary) =>
          setState(() => _summaryFuture = Future.value(Right(summary))),
    );
    _dirtyTracker = ProductDetailsDirtyTracker(
      runtime: _runtime,
      coordinator: _coordinator,
    );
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
      confirm: _unsavedChangesHandler.confirmLeave,
      discard: _unsavedChangesHandler.discardForGuard,
    );
  }

  Future<AppKey?> _reloadAfterConflict() async {
    try {
      final result = await _statusSync.loadSummary();
      if (!mounted) return ProductDetailsShellKeys.loadErrorDescription;
      return result.fold((failure) => failure.messageKey, (summary) {
        final previousRuntime = _runtime;
        final previousSubscription = _coordinatorSubscription;
        final previousDirtyTracker = _dirtyTracker;
        final previousStatusSync = _statusSync;

        unawaited(previousSubscription?.cancel() ?? Future<void>.value());
        unawaited(previousStatusSync.close());
        unawaited(previousDirtyTracker.close());
        setState(() {
          _anchorKeys.clear();
          _anchorScheduler.reset();
          _initializeRuntime();
          ProductDetailsPreviewPreloaders.preload(
      _scope,
      _runtime.previewSnapshots,
    );
          _coordinator.setBaseline(summary.updatedAt);
          _summaryFuture = Future.value(Right(summary));
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(previousRuntime.close());
        });
        return null;
      });
    } catch (_) {
      return ProductDetailsShellKeys.loadErrorDescription;
    }
  }

  @override
  void dispose() {
    _guard?.unregister(this);
    _coordinatorSubscription?.cancel();
    unawaited(_statusSync.close());
    unawaited(_dirtyTracker.close());
    unawaited(_runtime.close());
    super.dispose();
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
              onRetry: () => setState(() => _summaryFuture = _statusSync.loadSummary()),
              onBack: () => context.go(ProductsRoutes.products.path),
            );
          }
          return result.fold(
            (failure) => ProductDetailsFailureView(
              failure: failure,
              onRetry: () => setState(() => _summaryFuture = _statusSync.loadSummary()),
              onBack: () => context.go(ProductsRoutes.products.path),
            ),
            (summary) => _buildPage(context, summary),
          );
        },
      );

  Widget _buildPage(BuildContext context, ProductHeaderSummary summary) {
    _scope.onNavigate = (value) =>
        ProductDetailsNavigationMapper.navigate(context, value);
    _scope.onSave = _coordinator.save;
    _scope.onDraftChanged = _coordinator.refreshDirtyCount;
    final location = ProductDetailsNavigationMapper.location(context);
    final stage = ProductDetailsNavigationMapper.stageFor(location);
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
    _anchorScheduler.schedule(
      anchor: location.anchor,
      anchorKeys: _anchorKeys,
      fieldAnchorKeys: _scope.navigationTargets,
      isMounted: () => mounted,
    );

    return ProductDetailsPageBody(
      summary: summary,
      previewScopeBuilder: widget.previewScopeBuilder,
      previewColumnBuilder: widget.previewColumnBuilder,
      location: location,
      stage: stage,
      blocks: blocks,
      stageBlocks: stageBlocks,
      scope: _scope,
      coordinator: _coordinator,
      runtime: _runtime,
      anchorKeys: _anchorKeys,
      onNavigate: (value) =>
          ProductDetailsNavigationMapper.navigate(context, value),
      onSave: _coordinator.save,
      onDiscard: _coordinator.discard,
      onReloadConflict: _reloadAfterConflict,
      onNavigateToIssue: (key) =>
          ProductDetailsNavigationMapper.navigate(
            context,
            ProductDetailsNavigationMapper.locationForIssue(key),
          ),
    );
  }
}
