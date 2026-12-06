import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

/// Product identity under the page title: the name and status come first,
/// secondary facts (code, brand, variants) sit on a quieter second line.
class ProductDetailsHeaderSummary extends StatelessWidget {
  const ProductDetailsHeaderSummary({super.key, required this.summary});

  final ProductHeaderSummary summary;

  @override
  Widget build(BuildContext context) {
    final status = switch (summary.status) {
      'draft' => ProductDetailsShellKeys.statusDraft,
      'published' => ProductDetailsShellKeys.statusPublished,
      'archived' => ProductDetailsShellKeys.statusArchived,
      _ => ProductDetailsShellKeys.statusOther,
    };
    final tone = switch (summary.status) {
      'published' => AppBadgeTone.success,
      'archived' => AppBadgeTone.warning,
      _ => AppBadgeTone.neutral,
    };
    final code = summary.modelCode;
    final variants = ProductDetailsShellKeys.variantsCount.tr(
      context: context,
      namedArgs: {'count': '${summary.variantCount}'},
    );
    return Padding(
      padding: context.ui.padding.only(top: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              AppText.raw(summary.name, type: AppTextType.titleMedium),
              AppBadge(label: status, tone: tone),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.xs,
            children: [
              if (code != null && code.isNotEmpty)
                _MetaItem(
                  icon: AppIcons.tags,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw(
                      code,
                      type: AppTextType.codeMono,
                      color: context.ui.theme.colors.onSurfaceVariant,
                    ),
                  ),
                ),
              _MetaItem(
                icon: AppIcons.brands,
                child: _MetaText(
                  summary.brandName ??
                      ProductDetailsShellKeys.noBrand.tr(context: context),
                ),
              ),
              _MetaItem(icon: AppIcons.optionSets, child: _MetaText(variants)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.child});

  final AppIconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIcon(icon, size: AppIconSize.sm, tone: AppIconTone.neutral),
      context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
      Flexible(child: child),
    ],
  );
}

class _MetaText extends StatelessWidget {
  const _MetaText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => AppText.raw(
    text,
    type: AppTextType.bodySmall,
    color: context.ui.theme.colors.onSurfaceVariant,
    maxLines: 1,
    useEllipsis: true,
  );
}
