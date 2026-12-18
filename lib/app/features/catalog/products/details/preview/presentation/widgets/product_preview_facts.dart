import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/localization/preview_keys.dart';

/// Sizes as chips.
class ProductPreviewSizes extends StatelessWidget {
  const ProductPreviewSizes(this.labels, {super.key});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = AppSurfaceShape.pill.circular(context);
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: [
        for (final label in labels)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: scheme.outlineVariant,
                width: AppBorderWidth.thin.of(context),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.ui.spacing.md,
                vertical: context.ui.spacing.xs,
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: AppText.raw(label, type: AppTextType.labelMedium),
              ),
            ),
          ),
      ],
    );
  }
}

/// Variant and barcode counters. Hides a counter that has no value.
class ProductPreviewCounters extends StatelessWidget {
  const ProductPreviewCounters({
    super.key,
    this.variantCount,
    this.barcodeCount,
  });

  final int? variantCount;
  final int? barcodeCount;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.ui.spacing.lg,
    runSpacing: context.ui.spacing.sm,
    children: [
      if (variantCount != null)
        _Counter(
          icon: AppIcons.checklist,
          text: ProductPreviewKeys.variantsCount.tr(
            context: context,
            namedArgs: {'count': variantCount.toString()},
          ),
        ),
      if (barcodeCount != null)
        _Counter(
          icon: AppIcons.scan,
          text: ProductPreviewKeys.barcodesCount.tr(
            context: context,
            namedArgs: {'count': barcodeCount.toString()},
          ),
        ),
    ],
  );
}

class _Counter extends StatelessWidget {
  const _Counter({required this.icon, required this.text});

  final AppIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIcon(icon, size: AppIconSize.sm, tone: AppIconTone.neutral),
      context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
      AppText.raw(
        text,
        type: AppTextType.bodySmall,
        color: context.ui.theme.colors.onSurfaceVariant,
      ),
    ],
  );
}

/// Price row. Visible only when [access] is visible; otherwise shows a lock.
class ProductPreviewPriceRow extends StatelessWidget {
  const ProductPreviewPriceRow({
    super.key,
    required this.access,
    required this.price,
  });

  final ProductPreviewPriceAccess access;
  final ProductPreviewPrice? price;

  @override
  Widget build(BuildContext context) {
    final muted = context.ui.theme.colors.onSurfaceVariant;
    if (access == ProductPreviewPriceAccess.restricted) {
      return Row(
        children: [
          AppIcon(
            AppIcons.lock,
            size: AppIconSize.sm,
            tone: AppIconTone.neutral,
          ),
          context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
          Expanded(
            child: AppText(
              ProductPreviewKeys.priceRestricted,
              type: AppTextType.bodySmall,
              color: muted,
            ),
          ),
        ],
      );
    }
    final current = price;
    if (current == null) {
      return AppText(
        ProductPreviewKeys.priceNotSet,
        type: AppTextType.bodySmall,
        color: muted,
      );
    }
    final to = current.to;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AppText.raw(
        to == null ? current.from : '${current.from} – $to',
        type: AppTextType.amountLg,
      ),
    );
  }
}

/// Completeness bar plus the missing-items message.
class ProductPreviewCompletenessBar extends StatelessWidget {
  const ProductPreviewCompletenessBar(this.completeness, {super.key});

  final ProductPreviewCompleteness completeness;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.ui.theme.colors;
    final complete = completeness.isComplete;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppSurfaceShape.pill.circular(context),
          child: LinearProgressIndicator(
            value: completeness.ratio,
            minHeight: context.ui.spacing.sm,
            color: complete ? scheme.primary : scheme.tertiary,
            backgroundColor: colors.surfaceContainerHighest,
          ),
        ),
        context.ui.spacing.gap(AppSpacing.xs),
        AppText.raw(
          complete
              ? ProductPreviewKeys.completenessDone.tr(context: context)
              : ProductPreviewKeys.completenessMissing.tr(
                  context: context,
                  namedArgs: {'count': completeness.missingCount.toString()},
                ),
          type: AppTextType.bodySmall,
          color: colors.onSurfaceVariant,
        ),
      ],
    );
  }
}
