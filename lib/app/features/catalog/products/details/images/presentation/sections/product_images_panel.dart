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

class ProductImagesPanel extends StatelessWidget {
  const ProductImagesPanel({
    super.key,
    required this.section,
    required this.canManage,
    required this.addRevision,
    required this.onAdded,
  });

  final ProductImagesSection section;
  final bool canManage;
  final int addRevision;
  final VoidCallback onAdded;

  @override
  Widget build(BuildContext context) {
    if (section.loading) {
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
              onPressed: section.load,
            ),
          ),
        ],
      );
    }
    final images = section.visibleImages;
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
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1200
                ? 3
                : constraints.maxWidth >= 600
                    ? 2
                    : 1;
            final gap = AppSpacing.md.of(context);
            final width =
                (constraints.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var index = 0; index < images.length; index++)
                  SizedBox(
                    width: width,
                    child: ProductImageTile(
                      key: ValueKey(images[index].key),
                      image: images[index],
                      section: section,
                      canManage: canManage,
                      index: index,
                      count: images.length,
                    ),
                  ),
                if (canManage)
                  SizedBox(
                    width: width,
                    child: AppImageUploadField(
                      key: ValueKey('product-image-add-$addRevision'),
                      value: null,
                      onChanged: (url) {
                        if (url == null) return;
                        section.addImage(url);
                        onAdded();
                      },
                      label: ProductImagesKeys.imageLabel.tr(context: context),
                      policy: productImagePolicy,
                      uploader: (image) => section.uploadImage(image),
                      labels: const AppImageUploadFieldLabels(
                        sectionTitle: ProductImagesKeys.imageLabel,
                        upload: ProductImagesKeys.uploadImage,
                        replace: ProductImagesKeys.replaceImage,
                        remove: ProductImagesKeys.removeImage,
                        dropHint: ProductImagesKeys.dropHint,
                      ),
                      previewSize: AppLogoSize.large,
                    ),
                  ),
                if (images.isEmpty && !canManage)
                  const AppEmptyState(
                    icon: AppIcons.brokenImage,
                    titleKey: ProductImagesKeys.noProductImages,
                    descriptionKey: ProductImagesKeys.imagesDescription,
                    compact: true,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
