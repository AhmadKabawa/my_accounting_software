import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Labels are supplied in reading order. The full label identifies a value
/// without relying on its position, bar height or colour.
class CountPoint {
  const CountPoint({
    required this.label,
    required this.fullLabel,
    required this.value,
    this.emphasized = false,
  }) : assert(value >= 0);

  final String label;
  final String fullLabel;
  final int value;
  final bool emphasized;
}

/// Short series of non-negative counts. Compares against the largest count,
/// always from zero. Falls back to full-label rows when columns cannot fit.
class AppCountChart extends StatelessWidget {
  const AppCountChart({
    super.key,
    required this.points,
    this.horizontal = false,
  });

  /// Use complete category names with bars growing from the reading edge.
  final bool horizontal;

  final List<CountPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    final peak = points
        .map((point) => point.value)
        .reduce((a, b) => a > b ? a : b);
    final ui = context.ui;
    final local = MaterialLocalizations.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = constraints.maxWidth / points.length;
        final rows =
            !cell.isFinite ||
            cell < scaler.scale(AppComponentSize.tiny.of(context)) ||
            points.any((point) => local.formatDecimal(point.value).length > 4);
        final children = <Widget>[];
        for (final point in points) {
          final count = local.formatDecimal(point.value);
          final highlighted = point.emphasized;
          final color = highlighted
              ? ui.theme.colors.primary
              : ui.theme.colors.onSurface;
          final label = AppText.raw(
            count,
            type: AppTextType.labelLarge,
            color: color,
          );
          if (horizontal) {
            children.add(
              Semantics(
                label: point.fullLabel,
                value: count,
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (children.isNotEmpty) ui.spacing.gap(AppSpacing.md),
                    Wrap(
                      spacing: ui.spacing.sm,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppText.raw(
                          point.fullLabel,
                          type: AppTextType.bodyMedium,
                        ),
                        AppText.raw(count, type: AppTextType.amountLg),
                      ],
                    ),
                    ui.spacing.gap(AppSpacing.xs),
                    Container(
                      height: ui.spacing.sm,
                      alignment: AlignmentDirectional.centerStart,
                      decoration: BoxDecoration(
                        color: ui.theme.colors.surfaceContainerHighest,
                        borderRadius: ui.radius.sm,
                      ),
                      child: FractionallySizedBox(
                        widthFactor: peak == 0 ? 0 : point.value / peak,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: ui.theme.colors.primary,
                            borderRadius: ui.radius.sm,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            continue;
          }
          if (rows) {
            children.add(
              Padding(
                padding: ui.padding.symmetric(vertical: AppSpacing.xs),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: ui.spacing.sm,
                  children: [
                    AppText.raw(point.fullLabel, type: AppTextType.bodySmall),
                    label,
                  ],
                ),
              ),
            );
            continue;
          }
          children.add(
            Expanded(
              child: Semantics(
                label: point.fullLabel,
                value: count,
                excludeSemantics: true,
                child: Tooltip(
                  message: point.fullLabel,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(fit: BoxFit.scaleDown, child: label),
                      ui.spacing.gap(AppSpacing.xs),
                      Container(
                        height: ui.size.height(AppComponentSize.cardHeight) / 2,
                        width: ui.spacing.lg,
                        decoration: BoxDecoration(
                          color: ui.theme.colors.surfaceContainerHighest,
                          borderRadius: ui.radius.sm,
                        ),
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: peak == 0 ? 0 : point.value / peak,
                          widthFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: highlighted
                                  ? ui.theme.colors.primary
                                  : ui.theme.colors.inversePrimary,
                              borderRadius: ui.radius.sm,
                            ),
                          ),
                        ),
                      ),
                      ui.spacing.gap(AppSpacing.xs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AppText.raw(
                          point.label,
                          type: highlighted
                              ? AppTextType.labelLarge
                              : AppTextType.bodySmall,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return horizontal || rows
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              );
      },
    );
  }
}
