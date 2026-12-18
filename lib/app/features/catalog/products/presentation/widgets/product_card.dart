import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_identity.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_primary_image.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_status_badge.dart';

/// How [ProductCard] arranges its content.
enum ProductCardLayout {
  /// Image beside the text, for the list/card view (full width).
  row,

  /// Image on top and centered content, for the grid view (narrow tile).
  tile,
}

/// Body of one product in the card and grid views.
///
/// The surrounding card (padding, selection, tap, row actions) comes from the
/// core data view, so this widget adds no padding or border of its own. Facts
/// that have no value are left out instead of printing "unavailable".
///
/// It only shows what [Product] carries today. Permission-gated figures such
/// as price or stock belong here once the list data source provides them.
class ProductCard extends StatelessWidget {
  const ProductCard(this.product, {super.key})
    : layout = ProductCardLayout.row;

  const ProductCard.tile(this.product, {super.key})
    : layout = ProductCardLayout.tile;

  final Product product;
  final ProductCardLayout layout;

  @override
  Widget build(BuildContext context) => switch (layout) {
    ProductCardLayout.row => _rowLayout(context),
    ProductCardLayout.tile => _tileLayout(context),
  };

  Widget _rowLayout(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ProductIdentity(product, nameType: AppTextType.titleSmall),
      context.ui.spacing.gap(AppSpacing.sm),
      Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [ProductStatusBadge(product.status), ..._facts(context)],
      ),
    ],
  );

  Widget _tileLayout(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: ProductPrimaryImage(
          product.primaryImageUrl,
          size: AppComponentSize.logoPreview,
        ),
      ),
      context.ui.spacing.gap(AppSpacing.sm),
      AppText.raw(
        product.name,
        type: AppTextType.titleSmall,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      if (product.modelCode case final modelCode?)
        ProductModelCode(modelCode, textAlign: TextAlign.center),
      context.ui.spacing.gap(AppSpacing.sm),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [ProductStatusBadge(product.status), ..._facts(context)],
      ),
    ],
  );

  List<Widget> _facts(BuildContext context) {
    final colorCount = product.colorCount;
    final variantCount = product.variantCount;
    return [
      if (product.brandName case final brand?)
        _ProductFact(
          icon: AppIcons.brands,
          label: ProductsKeys.brand,
          value: brand,
        ),
      if (product.productTypeName case final type?)
        _ProductFact(
          icon: AppIcons.productTypes,
          label: ProductsKeys.productType,
          value: type,
        ),
      if (product.primaryCategoryName case final category?)
        _ProductFact(
          icon: AppIcons.categories,
          label: ProductsKeys.category,
          value: category,
        ),
      if (colorCount != null && colorCount > 0)
        _ProductFact(
          icon: AppIcons.colors,
          label: ProductsKeys.colors,
          value: ProductsKeys.colorCountLabel.tr(
            context: context,
            namedArgs: {'count': colorCount.toString()},
          ),
        ),
      if (variantCount != null)
        _ProductFact(
          icon: AppIcons.checklist,
          label: ProductsKeys.variants,
          value: ProductsKeys.variantCountLabel.tr(
            context: context,
            namedArgs: {'count': variantCount.toString()},
          ),
        ),
    ];
  }
}

/// Icon + value; [label] names the icon for screen readers.
class _ProductFact extends StatelessWidget {
  const _ProductFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final AppIconData icon;
  final AppKey label;
  final String value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${label.tr(context: context)}: $value',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: AppIconSize.sm, tone: AppIconTone.neutral),
        context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
        Flexible(
          child: AppText.raw(
            value,
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}
