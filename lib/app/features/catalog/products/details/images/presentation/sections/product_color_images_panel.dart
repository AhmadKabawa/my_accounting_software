import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image_upload/app_image_upload_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_logo_thumb/app_logo_thumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_image_tiles.dart';

class ProductColorImagesPanel extends StatelessWidget {
  const ProductColorImagesPanel({
    super.key,
    required this.colors,
    required this.section,
    required this.canManage,
    required this.loadedColorIds,
    required this.addRevisions,
    required this.onAdded,
  });

  final List<Map<String, Object?>> colors;
  final ProductColorImagesSection section;
  final bool canManage;
  final List<int> loadedColorIds;
  final Map<int, int> addRevisions;
  final ValueChanged<int> onAdded;

  @override
  Widget build(BuildContext context) {
    final persisted = colors.where((color) {
      final key = color['key'];
      return key is String && key.startsWith('id:') && color['id'] is int;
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
          ],
          const AppEmptyState(
            icon: AppIcons.brokenImage,
            titleKey: ProductImagesKeys.noSavedColors,
            descriptionKey: ProductImagesKeys.saveProductFirst,
            compact: true,
          ),
        ],
      );
    }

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
        for (final color in persisted) ...[
          ColorImageGroup(
            color: color,
            section: section,
            canManage: canManage,
            addRevision: addRevisions[_asInt(color['id'])] ?? 0,
            onAdded: onAdded,
          ),
          SizedBox(height: AppSpacing.md.of(context)),
        ],
        for (final color in temporary) ...[
          AppText.raw('${color['name'] ?? ''}', type: AppTextType.titleSmall),
          SizedBox(height: AppSpacing.sm.of(context)),
          const InlineBanner(
            messageKey: ProductImagesKeys.saveProductFirst,
            variant: InlineBannerVariant.info,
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

  int _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
}
