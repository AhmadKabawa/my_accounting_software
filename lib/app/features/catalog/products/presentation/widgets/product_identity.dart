import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_primary_image.dart';

/// Image, name and model code of one product.
///
/// The single identity block shared by the table's product cell and the list
/// card, so a change to how a product is identified lands in both.
class ProductIdentity extends StatelessWidget {
  const ProductIdentity(
    this.product, {
    super.key,
    this.imageSize = AppComponentSize.large,
    this.nameType = AppTextType.bodyMedium,
  });

  final Product product;
  final AppComponentSize imageSize;
  final AppTextType nameType;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      ProductPrimaryImage(product.primaryImageUrl, size: imageSize),
      context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(
              product.name,
              type: nameType,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (product.modelCode case final modelCode?)
              ProductModelCode(modelCode),
          ],
        ),
      ),
    ],
  );
}

/// "Model code: X", always left-to-right because codes are Latin tokens.
class ProductModelCode extends StatelessWidget {
  const ProductModelCode(this.modelCode, {super.key, this.textAlign});

  final String modelCode;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: AppText.raw(
      '${ProductsKeys.modelCode.tr(context: context)}: $modelCode',
      type: AppTextType.bodySmall,
      color: context.ui.theme.colors.onSurfaceVariant,
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );
}
