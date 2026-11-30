import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

const double _identityIconContainerSize = 48;
const double _identityIconRadius = 14;
const double _identityContentGap = 12;

class ProductTypeBasicsSection extends StatelessWidget {
  const ProductTypeBasicsSection({
    super.key,
    required this.productType,
    this.onEdit,
  });

  final ProductType productType;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final description = productType.description?.trim();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: _identityIconContainerSize,
                height: _identityIconContainerSize,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(_identityIconRadius),
                ),
                child: AppIcon(
                  AppIcons.catalog,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: _identityContentGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.raw(
                      productType.name,
                      type: AppTextType.titleMedium,
                    ),
                    context.ui.spacing.gap(AppSpacing.xs),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: context.ui.spacing.sm,
                      runSpacing: context.ui.spacing.xs,
                      children: [
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: AppText.raw(
                            productType.code,
                            type: AppTextType.labelSmall,
                          ),
                        ),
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
              ),
            ],
          ),
          if (onEdit != null) ...[
            context.ui.spacing.gap(AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppButton(
                ProductTypesKeys.editBasics,
                variant: AppButtonVariant.outlined,
                size: AppButtonSize.small,
                onPressed: onEdit,
              ),
            ),
          ],
          context.ui.spacing.gap(AppSpacing.md),
          AppText.raw(
            description?.isNotEmpty == true
                ? description!
                : ProductTypesKeys.noDescription.tr(context: context),
            type: AppTextType.bodyMedium,
          ),
          context.ui.spacing.gap(AppSpacing.md),
          Divider(color: colors.outlineVariant, height: 1),
          context.ui.spacing.gap(AppSpacing.md),
          _ProductTypeDetailValue(
            label: ProductTypesKeys.sortOrderLabel,
            value: productType.sortOrder.toString(),
            ltr: true,
          ),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, type: AppTextType.labelSmall),
      context.ui.spacing.gap(AppSpacing.xs),
      Directionality(
        textDirection: ltr ? TextDirection.ltr : Directionality.of(context),
        child: AppText.raw(value),
      ),
    ],
  );
}
