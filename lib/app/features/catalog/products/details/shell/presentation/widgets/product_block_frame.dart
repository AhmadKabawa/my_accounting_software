import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

/// Card around one editor block: a header (reference tag, title, description,
/// save badge), a divider, then the block's own fields.
class ProductBlockFrame extends StatelessWidget {
  const ProductBlockFrame({
    super.key,
    required this.spec,
    required this.readOnly,
    required this.child,
    this.highlighted = false,
  });

  final ProductBlockSpec spec;
  final bool readOnly;
  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: context.ui.padding.only(bottom: AppSpacing.md),
    child: TweenAnimationBuilder<double>(
      key: ValueKey(highlighted),
      tween: Tween<double>(begin: highlighted ? 1 : 0, end: 0),
      duration: const Duration(milliseconds: 1600),
      builder: (context, highlight, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: context.ui.radius.md,
          border: Border.all(
            color: context.ui.theme.colors.primary.withValues(alpha: highlight),
            width: highlight > 0 ? 2 : 0,
          ),
        ),
        child: child,
      ),
      child: AppCard(
        key: ValueKey(spec.anchorId),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BlockHeader(spec: spec),
            const AppDivider(),
            context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
            child,
          ],
        ),
      ),
    ),
  );
}

class _BlockHeader extends StatelessWidget {
  const _BlockHeader({required this.spec});

  final ProductBlockSpec spec;

  @override
  Widget build(BuildContext context) {
    final onSurfaceVariant = context.ui.theme.colors.onSurfaceVariant;
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(spec.titleKey, type: AppTextType.titleMedium),
        context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
        AppText(
          spec.descriptionKey,
          type: AppTextType.bodySmall,
          color: onSurfaceVariant,
        ),
      ],
    );
    final tag = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: context.ui.radius.sm,
        border: Border.all(color: context.ui.theme.colors.outlineVariant),
      ),
      child: Padding(
        padding: context.ui.padding.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: AppText.raw(
          spec.id,
          type: AppTextType.labelSmall,
          color: onSurfaceVariant,
        ),
      ),
    );
    final badge = AppBadge(
      label: spec.badgeKey ?? ProductDetailsShellKeys.saveWithDefinition,
      size: AppBadgeSize.small,
    );
    final gap = context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >
            context.ui.size.width(
              AppComponentSize.cardWidth,
              mode: ResponsiveMode.adaptiveOnly,
            );
        final top = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tag,
            gap,
            Expanded(child: titleBlock),
            if (wide) ...[gap, badge],
          ],
        );
        if (wide) return top;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            top,
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
            badge,
          ],
        );
      },
    );
  }
}
