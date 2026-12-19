import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

class ProductTypeBasicsSection extends StatelessWidget {
  const ProductTypeBasicsSection({
    super.key,
    required this.productType,
    this.onEdit,
  });

  final ProductType productType;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: AppText(
                ProductTypesKeys.basics,
                type: AppTextType.titleMedium,
              ),
            ),
            if (onEdit != null)
              AppButton(
                ProductTypesKeys.editBasics,
                variant: AppButtonVariant.outlined,
                size: AppButtonSize.small,
                onPressed: onEdit,
              ),
          ],
        ),
        context.ui.spacing.gap(AppSpacing.md),
        Wrap(
          spacing: context.ui.spacing.lg,
          runSpacing: context.ui.spacing.md,
          children: [
            _ProductTypeDetailValue(
              label: ProductTypesKeys.codeLabel,
              value: productType.code,
              ltr: true,
            ),
            _ProductTypeDetailValue(
              label: ProductTypesKeys.products,
              value:
                  productType.productCount?.toString() ??
                  ProductTypesKeys.usageUnknown.tr(context: context),
              ltr: true,
            ),
            _ProductTypeDetailValue(
              label: ProductTypesKeys.descriptionLabel,
              value: productType.description?.trim().isNotEmpty == true
                  ? productType.description!
                  : ProductTypesKeys.noDescription.tr(context: context),
            ),
            _ProductTypeDetailValue(
              label: ProductTypesKeys.sortOrderLabel,
              value: productType.sortOrder.toString(),
              ltr: true,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  ProductTypesKeys.status,
                  type: AppTextType.labelSmall,
                ),
                context.ui.spacing.gap(AppSpacing.xs),
                AppBadge(
                  label: productType.isActive
                      ? ProductTypesKeys.active
                      : ProductTypesKeys.inactive,
                  tone: productType.isActive
                      ? AppBadgeTone.success
                      : AppBadgeTone.neutral,
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}

class _ProductTypeDetailValue extends StatelessWidget {
  const _ProductTypeDetailValue({
    required this.label,
    required this.value,
    this.ltr = false,
  });

  final AppKey label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: context.ui.size.width(AppComponentSize.cardWidth),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(label, type: AppTextType.labelSmall),
        context.ui.spacing.gap(AppSpacing.xs),
        Directionality(
          textDirection: ltr ? TextDirection.ltr : Directionality.of(context),
          child: AppText.raw(value),
        ),
      ],
    ),
  );
}
