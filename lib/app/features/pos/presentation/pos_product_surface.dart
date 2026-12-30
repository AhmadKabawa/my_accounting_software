import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';

class PosProductSurface extends StatelessWidget {
  const PosProductSurface({
    super.key,
    required this.strip,
    required this.expanded,
    required this.media,
    required this.title,
    required this.price,
    required this.status,
    required this.options,
    required this.action,
    this.onTap,
  });

  final bool strip, expanded;
  final Widget media, title, price, status, options, action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final gap = context.ui.spacing.sm;
    final identity = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        context.ui.spacing.gap(AppSpacing.xs),
        price,
        status,
      ],
    );
    final details = [
      if (expanded) ...[
        context.ui.spacing.gap(AppSpacing.xs),
        options,
      ],
      context.ui.spacing.gap(AppSpacing.xs),
      action,
    ];
    return AppCard(
      key: ValueKey(strip ? 'pos.product.strip' : 'pos.product.card'),
      padding: AppSpacing.sm,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide = strip && AppProductCard.horizontal(context, bounds.maxWidth);
          final photo = SizedBox(
            height: AppComponentSize.gridTileHeight.of(context) / (strip ? 3 : 2),
            child: media,
          );
          if (wide) {
            return Row(children: [
              SizedBox(
                width: AppComponentSize.gridTileHeight.of(context) / 2,
                child: photo,
              ),
              SizedBox(width: gap),
              Expanded(child: identity),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: details,
                ),
              ),
            ]);
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (strip)
                Row(children: [
                  SizedBox(
                    width: AppComponentSize.gridTileHeight.of(context) / 3,
                    child: photo,
                  ),
                  SizedBox(width: gap),
                  Expanded(child: identity),
                ])
              else ...[
                photo,
                SizedBox(height: gap),
                identity,
              ],
              ...details,
            ],
          );
        },
      ),
    );
  }
}
