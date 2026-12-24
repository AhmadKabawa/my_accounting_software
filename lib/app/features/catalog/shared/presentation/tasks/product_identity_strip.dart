import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_context.dart';
import 'product_task_keys.dart';

class ProductIdentityStrip extends StatelessWidget {
  const ProductIdentityStrip({super.key, required this.product, this.compact = false});
  final ProductContext product;
  final bool compact;
  @override
  Widget build(BuildContext context) => compact ? _compact(context) : Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.xs,
    children: [
      Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppText.raw(product.name, type: AppTextType.titleMedium),
          if (product.modelCode case final code?)
            AppText.raw(code, type: AppTextType.codeMono),
        ],
      ),
      Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final color in product.colors)
            AppColorSwatch(hex: color.swatchHex, semanticLabel: color.name),
          AppText.raw(
            ProductTaskKeys.dimensions.tr(
              context: context,
              namedArgs: {
                'colors': product.colors.length.toString(),
                'sizes': product.sizes.length.toString(),
                'active': product.activeCount.toString(),
                'inactive': product.inactiveCount.toString(),
              },
            ),
            type: AppTextType.bodySmall,
          ),
        ],
      ),
    ],
  );
  Widget _compact(BuildContext context) => Row(
    spacing: context.ui.spacing.sm,
    children: [
      if (product.primaryImage case final image? when image.isNotEmpty)
        AppImage.square(
          image,
          size: AppComponentSize.avatar.of(context),
          shape: AppImageShape.rounded,
          semanticsLabel: product.name,
        )
      else
        const AppIcon(AppIcons.products),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: context.ui.spacing.xs,
          children: [
            AppText.raw(product.name, type: AppTextType.titleMedium, maxLines: 1),
            if (product.modelCode case final code?)
              AppText.raw(code, type: AppTextType.codeMono, maxLines: 1),
          ],
        ),
      ),
    ],
  );
}
