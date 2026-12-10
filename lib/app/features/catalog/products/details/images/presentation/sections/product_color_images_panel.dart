import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_image_tiles.dart';

class ProductColorImagesPanel extends StatelessWidget {
  const ProductColorImagesPanel({
    super.key,
    required this.colors,
    required this.section,
    required this.canManage,
    required this.loadedColorIds,
    this.onSave,
  });

  final List<Map<String, Object?>> colors;
  final ProductColorImagesSection section;
  final bool canManage;
  final List<int> loadedColorIds;
  final Future<void> Function()? onSave;

  @override
  Widget build(BuildContext context) {
    final persisted = colors.where((color) {
      final key = color['key'];
      return key is String && key.startsWith('id:') && color['id'] is int && (color['id'] as int) > 0;
    }).toList(growable: false);
    final temporary = colors.where((color) {
      final key = color['key'];
      return key is String && key.startsWith('temp:');
    }).toList(growable: false);

    if (section.loading && colors.isNotEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (section.failed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineBanner(
            messageKey: ProductImagesKeys.loadFailed,
            variant: InlineBannerVariant.error,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductImagesKeys.retry,
              variant: AppButtonVariant.text,
              onPressed: () => section.loadForColors(loadedColorIds),
            ),
          ),
        ],
      );
    }
    if (colors.isEmpty) {
      return const AppEmptyState(
        icon: AppIcons.brokenImage,
        titleKey: ProductImagesKeys.noSavedColors,
        descriptionKey: ProductImagesKeys.saveProductFirst,
        compact: true,
      );
    }

    final colorsWithImages = persisted.where((color) {
      final id = color['id'];
      return section.visibleImages.any((image) => image.productColorId == id);
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (section.cleanupFailed) ...[
          const InlineBanner(
            messageKey: ProductImagesKeys.cleanupFailed,
            variant: InlineBannerVariant.error,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductImagesKeys.retryCleanup,
              variant: AppButtonVariant.text,
              onPressed: section.retryPendingCleanup,
            ),
          ),
          SizedBox(height: AppSpacing.sm.of(context)),
        ],
        if (persisted.isNotEmpty)
          AppCard(
          padding: AppSpacing.md,
          child: Row(
            children: [
              Expanded(
                child: AppText(
                  ProductImagesKeys.colorCoverage,
                  type: AppTextType.titleSmall,
                ),
              ),
              AppText.raw(
                '$colorsWithImages / ${persisted.length}',
                type: AppTextType.titleSmall,
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.md.of(context)),
        for (final color in persisted) ...[
          ColorImageGroup(
            color: color,
            section: section,
            canManage: canManage,
          ),
          SizedBox(height: AppSpacing.md.of(context)),
        ],
        for (final color in temporary) ...[
          AppCard(
            padding: AppSpacing.md,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText.raw('${color['name'] ?? ''}', type: AppTextType.titleSmall),
                SizedBox(height: AppSpacing.sm.of(context)),
                const InlineBanner(
                  messageKey: ProductImagesKeys.saveColorsFirst,
                  variant: InlineBannerVariant.info,
                ),
                SizedBox(height: AppSpacing.sm.of(context)),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: onSave == null
                      ? const AppButton(
                          ProductPublishKeys.saveNow,
                          onPressed: null,
                        )
                      : BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
                          builder: (context, saveState) => AppButton(
                            ProductPublishKeys.saveNow,
                            onPressed: saveState.status == SaveStatus.saving
                                ? null
                                : () => onSave!(),
                            isLoading: saveState.status == SaveStatus.saving,
                          ),
                        ),
                ),
              ],
            ),
          ),
          SizedBox(height: AppSpacing.md.of(context)),
        ],
        if (persisted.isEmpty && temporary.isEmpty)
          const AppEmptyState(
            icon: AppIcons.brokenImage,
            titleKey: ProductImagesKeys.noSavedColors,
            descriptionKey: ProductImagesKeys.saveProductFirst,
            compact: true,
          ),
      ],
    );
  }
}
