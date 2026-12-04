import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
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
        context.ui.spacing.gap(AppSpacing.lg, axis: Axis.horizontal),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.raw(
                product.name,
                type: AppTextType.titleSmall,
                maxLines: 3,
              ),
              if (product.modelCode case final modelCode?) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText.raw(
                    '${ProductsKeys.modelCode.tr(context: context)}: $modelCode',
                    type: AppTextType.bodySmall,
                    color: context.ui.theme.colors.onSurfaceVariant,
                  ),
                ),
              ],
              context.ui.spacing.gap(AppSpacing.sm),
              ProductStatusBadge(product.status),
              if (product.productTypeName case final typeName?)
                _MetadataRow(
                  icon: AppIcons.productTypes,
                  label: ProductsKeys.productType.tr(context: context),
                  value: typeName,
                ),
              if (product.primaryCategoryName case final categoryName?)
                _MetadataRow(
                  icon: AppIcons.categories,
                  label: ProductsKeys.category.tr(context: context),
                  value: categoryName,
                ),
              _MetadataRow(
                icon: AppIcons.brands,
                label: ProductsKeys.brand.tr(context: context),
                value:
                    product.brandName ??
                    ProductsKeys.unavailable.tr(context: context),
              ),
              if (product.colorCount != null)
                _MetadataRow(
                  icon: AppIcons.colors,
                  label: ProductsKeys.colorCountLabel.tr(
                    context: context,
                    namedArgs: {'count': product.colorCount.toString()},
                  ),
                  value: '',
                ),
              _MetadataRow(
                icon: AppIcons.checklist,
                label: ProductsKeys.variantCountLabel.tr(
                  context: context,
                  namedArgs: {
                    'count':
                        product.variantCount?.toString() ??
                        ProductsKeys.unavailable.tr(context: context),
                  },
                ),
                value: '',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final AppIconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.ui.spacing.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(
          icon,
          size: AppIconSize.sm,
          color: context.ui.theme.colors.onSurfaceVariant,
        ),
        context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
        Expanded(
          child: AppText.raw(
            value.isEmpty ? label : '$label: $value',
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
            maxLines: 2,
          ),
        ),
      ],
    ),
  );
}
