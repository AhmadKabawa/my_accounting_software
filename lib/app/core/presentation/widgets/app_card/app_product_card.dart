import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'app_card.dart';

enum ProductCardLayout { images, compact, list }

/// Content-sized product surface. Callers own media loading, prices, option
/// controls and actions. Omit [options] for a fast, cover-only catalog.
class AppProductCard extends StatelessWidget {
  const AppProductCard({
    super.key,
    required this.layout,
    required this.title,
    required this.price,
    required this.status,
    required this.action,
    this.media,
    this.options,
    this.accessory,
    this.onTap,
    this.uniform = false,
  });

  final ProductCardLayout layout;
  final Widget title, price, status, action;
  final Widget? media, options, accessory;
  final VoidCallback? onTap;
  final bool uniform;

  static double band(BuildContext context) {
    final font = Theme.of(context).textTheme.bodyMedium!.fontSize!;
    final scale = MediaQuery.textScalerOf(context).scale(font) / font;
    return AppComponentSize.xLarge.of(context) * scale.clamp(1.0, double.infinity);
  }

  static bool horizontal(BuildContext context, double width) =>
      width >= AppComponentSize.detailsPanelWidth.of(context) * 2 &&
      band(context) <= AppComponentSize.xLarge.of(context);

  static double extent(BuildContext context, ProductCardLayout layout, double width) {
    final rows = layout == ProductCardLayout.list && horizontal(context, width)
        ? 2
        : 5;
    final cover = layout == ProductCardLayout.images
        ? AppComponentSize.gridTileHeight.of(context) / 2
        : 0.0;
    return cover + rows * band(context) + context.ui.spacing.xs * 2;
  }

  Widget _uniform(BuildContext context) {
    final unit = band(context);
    final gap = context.ui.spacing.xs;
    Widget slot(Widget child, {int rows = 1}) => SizedBox(
      height: unit * rows,
      child: Align(alignment: AlignmentDirectional.centerStart, child: child),
    );
    final heading = Row(
      children: [
        Expanded(child: title),
        if (accessory != null) accessory!,
      ],
    );
    final details = Row(
      children: [
        Expanded(child: price),
        SizedBox(width: gap),
        Flexible(child: status),
      ],
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = layout == ProductCardLayout.list &&
            horizontal(context, bounds.maxWidth);
        final choices = options ?? const SizedBox.shrink();
        return AppCard(
          padding: AppSpacing.none,
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (layout == ProductCardLayout.images)
                SizedBox(
                  height: AppComponentSize.gridTileHeight.of(context) / 2,
                  child: media,
                ),
              Padding(
                padding: EdgeInsets.all(gap),
                child: wide
                    ? Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              children: [slot(heading), slot(details)],
                            ),
                          ),
                          SizedBox(width: gap),
                          Expanded(flex: 3, child: slot(choices, rows: 2)),
                          SizedBox(width: gap),
                          Expanded(flex: 2, child: action),
                        ],
                      )
                    : Column(
                        children: [
                          slot(heading),
                          slot(details),
                          slot(choices, rows: 2),
                          slot(action),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (uniform) return _uniform(context);
    final gap = context.ui.spacing.sm;
    final photo = layout == ProductCardLayout.images && media != null;
    final identity = Row(
      children: [
        Expanded(child: title),
        if (!photo && accessory != null) accessory!,
      ],
    );
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: AppSpacing.none,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (photo)
            SizedBox(
              height: AppComponentSize.imageDropZoneMinHeight.of(context),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  media!,
                  if (accessory != null)
                    PositionedDirectional(
                      top: gap,
                      end: gap,
                      child: Material(
                        color: scheme.surface,
                        shape: const CircleBorder(),
                        child: accessory,
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.all(gap),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final threshold = AppComponentSize.formDialogWidth.of(context);
                final font = Theme.of(context).textTheme.bodyMedium!.fontSize!;
                final scale = MediaQuery.textScalerOf(context).scale(font) / font;
                final wide = layout == ProductCardLayout.list &&
                    bounds.maxWidth >= threshold * scale;
                if (wide) {
                  return Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [identity, status],
                        ),
                      ),
                      SizedBox(width: gap),
                      Expanded(flex: 2, child: price),
                      SizedBox(width: gap),
                      Flexible(flex: 2, child: action),
                    ],
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identity,
                    price,
                    SizedBox(height: gap),
                    status,
                    SizedBox(height: gap),
                    action,
                  ],
                );
              },
            ),
          ),
          if (options != null)
            ColoredBox(
              color: scheme.surfaceContainerLow,
              child: Padding(padding: EdgeInsets.all(gap), child: options),
            ),
        ],
      ),
    );
  }
}
