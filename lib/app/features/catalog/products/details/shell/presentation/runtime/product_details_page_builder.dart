import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_anchor_scheduler.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_navigation_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_runtime.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_body.dart';

class ProductDetailsPageBuilder {
  const ProductDetailsPageBuilder._();

  static Widget build({
    required BuildContext context,
    required ProductHeaderSummary summary,
    required ProductPreviewScopeBuilder previewScopeBuilder,
    required ProductPreviewColumnBuilder previewColumnBuilder,
    required ProductDetailsScope scope,
    required ProductDraftCoordinatorCubit coordinator,
    required ProductDetailsRuntime runtime,
    required Map<String, GlobalKey> anchorKeys,
    required ProductDetailsAnchorScheduler anchorScheduler,
    required bool Function() isMounted,
    required Future<AppKey?> Function() onReloadConflict,
  }) {
    scope.onNavigate = (value) =>
        ProductDetailsNavigationMapper.navigate(context, value);
    scope.onSave = coordinator.save;
    scope.onDraftChanged = coordinator.refreshDirtyCount;
    final location = ProductDetailsNavigationMapper.location(context);
    final stage = ProductDetailsNavigationMapper.stageFor(location);
    if (stage == ProductStage.salesUnits) {
      final controller = scope.salesUnitsViewController;
      final nextTab = ProductDetailsSalesTabsMapper.tabFromLocation(location);
      if (controller != null && controller.state.activeTab != nextTab) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!isMounted()) return;
          final currentLocation = ProductDetailsNavigationMapper.location(
            context,
          );
          if (ProductDetailsNavigationMapper.stageFor(currentLocation) !=
              ProductStage.salesUnits) {
            return;
          }
          final currentTab =
              ProductDetailsSalesTabsMapper.tabFromLocation(currentLocation);
          if (controller.state.activeTab == currentTab) return;
          controller.syncFromTab(
            currentTab,
            canViewCosts: sl<AccessCubit>().can(
              const Permission('costs.view'),
            ),
          );
        });
      }
    }
    final stageBlocks = sl<ProductBlockRegistry>().all.toList()
      ..sort((left, right) {
        final stageOrder = left.stage.index.compareTo(right.stage.index);
        return stageOrder == 0 ? left.order.compareTo(right.order) : stageOrder;
      });
    final tabBlocks = stageBlocks
        .where(
          (block) =>
              block.tab == location.tab && block.subTab == location.subTab,
        )
        .toList();
    final blocks = location.section == null
        ? tabBlocks
        : tabBlocks
              .where((block) => block.section == location.section)
              .toList();
    anchorScheduler.schedule(
      anchor: location.anchor,
      anchorKeys: anchorKeys,
      fieldAnchorKeys: scope.navigationTargets,
      isMounted: isMounted,
    );

    return ProductDetailsPageBody(
      summary: summary,
      previewScopeBuilder: previewScopeBuilder,
      previewColumnBuilder: previewColumnBuilder,
      location: location,
      stage: stage,
      blocks: blocks,
      stageBlocks: stageBlocks,
      scope: scope,
      coordinator: coordinator,
      runtime: runtime,
      anchorKeys: anchorKeys,
      onNavigate: (value) =>
          ProductDetailsNavigationMapper.navigate(context, value),
      onSave: coordinator.save,
      onDiscard: coordinator.discard,
      onReloadConflict: onReloadConflict,
      onNavigateToIssue: (key) =>
          ProductDetailsNavigationMapper.navigate(
            context,
            ProductDetailsNavigationMapper.locationForIssue(key),
          ),
    );
  }
}
