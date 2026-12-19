import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_image_tile.dart';

class ColorImageGroup extends StatelessWidget {
  const ColorImageGroup({
    super.key,
    required this.color,
    required this.section,
    required this.canManage,
  });

  final Map<String, Object?> color;
  final ProductColorImagesSection section;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final id = color['id'] as int;
    final name = '${color['name'] ?? ''}';
    final images = section.visibleImages
        .where((image) => image.productColorId == id)
        .toList(growable: false);
    final hasImages = images.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: AppText.raw(name, type: AppTextType.titleSmall)),
            AppText.raw(
              hasImages
                  ? '${images.length} · ${ProductImagesKeys.colorHasImages.tr(context: context)}'
                  : ProductImagesKeys.colorMissingImages.tr(context: context),
              type: AppTextType.bodySmall,
            ),
          ],
        ),
        SizedBox(height: AppSpacing.sm.of(context)),
        if (images.isNotEmpty)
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
                        productColorId: id,
                      ),
                    ),
                ],
              );
            },
          )
        else if (!canManage)
          const AppEmptyState(
            icon: AppIcons.brokenImage,
            titleKey: ProductImagesKeys.noColorImages,
            descriptionKey: ProductImagesKeys.imagesDescription,
            compact: true,
          )
        else
          AppText(
            ProductImagesKeys.colorMissingImages,
            type: AppTextType.bodySmall,
          ),
      ],
    );
  }
}
