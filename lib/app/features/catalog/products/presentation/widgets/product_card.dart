import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_primary_image.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_status_badge.dart';

class ProductCard extends StatelessWidget {
  const ProductCard(this.product, {super.key});
  final Product product;

  @override
  Widget build(BuildContext context) => Padding(
    padding: context.ui.padding.all(AppSpacing.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductPrimaryImage(product.primaryImageUrl),
        context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.raw(
                product.name,
                type: AppTextType.titleSmall,
                maxLines: 2,
              ),
              if (product.modelCode case final modelCode?)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText.raw(modelCode),
                ),
              ProductStatusBadge(product.status),
              if (product.productTypeName case final typeName?)
                AppText.raw(
                  '${ProductsKeys.productType.tr(context: context)}: $typeName',
                  maxLines: 1,
                ),
              if (product.primaryCategoryName case final categoryName?)
                AppText.raw(
                  '${ProductsKeys.category.tr(context: context)}: $categoryName',
                  maxLines: 1,
                ),
              AppText.raw(
                product.brandName ??
                    ProductsKeys.unavailable.tr(context: context),
              ),
              if (product.colorCount != null)
                AppText.raw(
                  ProductsKeys.colorCountLabel.tr(
                    context: context,
                    namedArgs: {'count': product.colorCount.toString()},
                  ),
                ),
              AppText.raw(
                ProductsKeys.variantCountLabel.tr(
                  context: context,
                  namedArgs: {
                    'count':
                        product.variantCount?.toString() ??
                        ProductsKeys.unavailable.tr(context: context),
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
