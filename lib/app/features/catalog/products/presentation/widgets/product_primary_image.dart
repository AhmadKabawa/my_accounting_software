import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/extensions/app_saas_colors.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductPrimaryImage extends StatelessWidget {
  const ProductPrimaryImage(
    this.url, {
    super.key,
    this.size = AppComponentSize.large,
  });
  final String? url;

  /// Edge length token: the table and list card use the default, the grid
  /// tile passes a larger one.
  final AppComponentSize size;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url?.trim();
    final uri = imageUrl == null ? null : Uri.tryParse(imageUrl);
    final hasPublicUrl =
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.hasAuthority;
    final edge = size.of(context);
    final radius = AppRadius.lg.of(context);
    final fallback = SizedBox.square(
      dimension: edge,
      child: Center(child: AppIcon(AppIcons.brands, size: AppIconSize.lg)),
    );
    final Widget image;
    if (imageUrl != null && hasPublicUrl) {
      image = AppImage.square(imageUrl, size: edge, errorWidget: fallback);
    } else {
      image = fallback;
    }

    return Semantics(
      label: ProductsKeys.imageAlt.tr(context: context),
      image: true,
      child: Container(
        width: edge,
        height: edge,
        decoration: BoxDecoration(
          color:
              Theme.of(context).extension<AppSaasColors>()?.imageSurface ??
              context.ui.theme.colors.surface,
          border: Border.all(color: context.ui.theme.colors.outlineVariant),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: image,
        ),
      ),
    );
  }
}
