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
  });

  final ProductCardLayout layout;
  final Widget title, price, status, action;
  final Widget? media, options, accessory;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final gap = context.ui.spacing.xs;
    final horizontal = layout == ProductCardLayout.list;
    final heading = Row(
      children: [
        Expanded(child: title),
        if (accessory != null) accessory!,
      ],
    );
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        status,
        SizedBox(height: gap),
        price,
        if (options != null) options!,
      ],
    );
    return AppCard(
      padding: AppSpacing.sm,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (horizontal &&
              bounds.maxWidth >= AppComponentSize.detailsPanelWidth.of(context)) {
            return Row(
              children: [
                Expanded(child: details),
                SizedBox(width: gap),
                Flexible(child: action),
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (layout == ProductCardLayout.images && media != null)
                SizedBox(
                  height: AppComponentSize.gridTileHeight.of(context) / 2,
                  child: media,
                ),
              details,
              SizedBox(height: gap),
              action,
            ],
          );
        },
      ),
    );
  }
}
