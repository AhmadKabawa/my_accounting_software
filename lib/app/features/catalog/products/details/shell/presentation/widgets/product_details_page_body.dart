import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_runtime.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_navigation_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_content.dart';

class ProductDetailsPageBody extends StatelessWidget {
  const ProductDetailsPageBody({
    super.key,
    required this.summary,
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

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
        bloc: coordinator,
        builder: (context, _) => ProductPreviewScope(
          productName: summary.name,
          productStatusValue: summary.status,
          modelCode: summary.modelCode,
          brandName: summary.brandName,
          fallbackVariantCount: summary.variantCount,
          primaryImagePath: summary.primaryImagePath,
          primaryImageIsPrimary: summary.primaryImageIsPrimary,
          snapshots: runtime.previewSnapshots,
          hub: runtime.previewHub,
          child: ProductDetailsPageContent(
                  summary: summary,
                  location: location,
                  stage: stage,
                  blocks: blocks,
                  stageBlocks: stageBlocks,
                  scope: scope,
                  coordinator: coordinator,
                  dirtyStages: ProductDetailsNavigationMapper.dirtyStages(
                    scope.registry,
                  ),
                  anchorKeys: anchorKeys,
                  onNavigate: onNavigate,
                  locationForStage:
                      ProductDetailsNavigationMapper.locationForStage,
                  groupFor: ProductDetailsNavigationMapper.groupFor,
                  onSave: onSave,
                  onDiscard: onDiscard,
                  onReloadConflict: onReloadConflict,
                  onNavigateToIssue: onNavigateToIssue,
          ),
        ),
      );
}
