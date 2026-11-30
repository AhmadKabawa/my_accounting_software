import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductPrimaryImage extends StatelessWidget {
  const ProductPrimaryImage(this.path, {super.key});
  final String? path;

  @override
  Widget build(BuildContext context) {
    final imagePath = path?.trim();
    final uri = imagePath == null ? null : Uri.tryParse(imagePath);
    final size = AppComponentSize.large.of(context);
    if (imagePath == null || uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') || !uri.hasAuthority) {
      return SizedBox.square(
        dimension: size,
        child: Center(
          child: AppIcon(AppIcons.brands, size: AppIconSize.lg),
        ),
      );
    }
    return AppImage.square(
      imagePath,
      size: size,
      errorWidget: Center(
        child: AppIcon(AppIcons.brands, size: AppIconSize.lg),
      ),
      semanticsLabel: ProductsKeys.imageAlt.tr(context: context),
    );
  }
}
