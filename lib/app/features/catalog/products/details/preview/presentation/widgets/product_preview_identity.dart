import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/localization/preview_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart'
    show ProductStatus;

/// Name, model code, status and the static classification facts.
class ProductPreviewIdentity extends StatelessWidget {
  const ProductPreviewIdentity(this.data, {super.key});

  final ProductPreviewData data;

  static AppKey _statusKey(ProductStatus status) => switch (status) {
    ProductStatus.draft => ProductPreviewKeys.draft,
    ProductStatus.published => ProductPreviewKeys.published,
    ProductStatus.archived => ProductPreviewKeys.archived,
  };

  static AppBadgeTone _statusTone(ProductStatus status) => switch (status) {
    ProductStatus.draft => AppBadgeTone.warning,
    ProductStatus.published => AppBadgeTone.success,
    ProductStatus.archived => AppBadgeTone.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final name = data.name.trim();
    final modelCode = data.modelCode?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: name.isEmpty
                  ? AppText(
                      ProductPreviewKeys.untitled,
                      type: AppTextType.titleMedium,
                      color: context.ui.theme.colors.onSurfaceVariant,
                    )
                  : AppText.raw(
                      name,
                      type: AppTextType.titleMedium,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            AppBadge(
              label: _statusKey(data.status),
              tone: _statusTone(data.status),
            ),
          ],
        ),
        if (modelCode != null && modelCode.isNotEmpty) ...[
          context.ui.spacing.gap(AppSpacing.xs),
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(
              '${ProductPreviewKeys.modelCode.tr(context: context)}: $modelCode',
              type: AppTextType.codeMono,
              color: context.ui.theme.colors.onSurfaceVariant,
            ),
          ),
        ],
        context.ui.spacing.gap(AppSpacing.sm),
        if (data.brandName case final brand?)
          _FactRow(
            icon: AppIcons.brands,
            label: ProductPreviewKeys.brand,
            value: brand,
          ),
        if (data.categoryName case final category?)
          _FactRow(
            icon: AppIcons.categories,
            label: ProductPreviewKeys.category,
            value: category,
          ),
        if (data.productTypeName case final type?)
          _FactRow(
            icon: AppIcons.productTypes,
            label: ProductPreviewKeys.productType,
            value: type,
          ),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final AppIconData icon;
  final AppKey label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.ui.spacing.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: AppIconSize.sm, tone: AppIconTone.neutral),
        context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
        Expanded(
          child: AppText.raw(
            '${label.tr(context: context)}: $value',
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
            maxLines: 2,
          ),
        ),
      ],
    ),
  );
}
