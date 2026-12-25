import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_publish_keys.dart';

/// Card around one editor block. The registry ID remains an internal anchor;
/// the frame renders no numeric reference and no unconditional save badge.
class ProductBlockFrame extends StatelessWidget {
  const ProductBlockFrame({
    super.key,
    required this.spec,
    required this.scope,
    required this.coordinator,
    required this.child,
    this.highlighted = false,
  });

  final ProductBlockSpec spec;
  final ProductDetailsScope scope;
  final ProductDraftCoordinatorCubit coordinator;
  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
        bloc: coordinator,
        builder: (context, _) {
          final dirtyKeys = scope.registry.dirtyKeys;
          final hasUnsaved = spec.sectionKeys.any(dirtyKeys.contains);
          final header = _BlockHeader(
            spec: spec,
            scope: scope,
            hasUnsaved: hasUnsaved,
          );
          return Padding(
            padding: context.ui.padding.only(bottom: AppSpacing.md),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(highlighted),
              tween: Tween<double>(begin: highlighted ? 1 : 0, end: 0),
              duration: const Duration(milliseconds: 1600),
              builder: (context, highlight, cardChild) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: context.ui.radius.md,
                  border: Border.all(
                    color: context.ui.theme.colors.primary.withValues(
                      alpha: highlight,
                    ),
                    width: highlight > 0 ? AppBorderWidth.thick.of(context) : 0,
                  ),
                ),
                child: cardChild,
              ),
              child: AppCard(
                key: ValueKey(spec.anchorId),
                child: spec.collapsibleByDefault
                    ? AppCollapsible(header: header, child: child)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          header,
                          const AppDivider(),
                          context.ui.spacing.gap(
                            AppSpacing.xs,
                            axis: Axis.vertical,
                          ),
                          child,
                        ],
                      ),
              ),
            ),
          );
        },
      );
}

class _BlockHeader extends StatelessWidget {
  const _BlockHeader({
    required this.spec,
    required this.scope,
    required this.hasUnsaved,
  });

  final ProductBlockSpec spec;
  final ProductDetailsScope scope;
  final bool hasUnsaved;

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
    final badge = hasUnsaved
        ? const AppBadge(
            label: ProductPublishKeys.unsavedBadge,
            tone: AppBadgeTone.warning,
            size: AppBadgeSize.small,
          )
        : null;

    final action = spec.headerAction?.call(context, scope);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >
            context.ui.size.width(
              AppComponentSize.cardWidth,
              mode: ResponsiveMode.adaptiveOnly,
            );
        final gap = context.ui.spacing.sm;
        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: titleBlock),
            if (action != null) ...[
              SizedBox(width: gap),
              Flexible(child: action),
            ],
            if (badge != null) ...[SizedBox(width: gap), badge],
          ],
        );
        return Padding(
          padding: context.ui.padding.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: wide
              ? row
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    if (action != null) ...[
                      context.ui.spacing.gap(
                        AppSpacing.sm,
                        axis: Axis.vertical,
                      ),
                      action,
                    ],
                    if (badge != null) ...[
                      context.ui.spacing.gap(
                        AppSpacing.sm,
                        axis: Axis.vertical,
                      ),
                      badge,
                    ],
                  ],
                ),
        );
      },
    );
  }
}
