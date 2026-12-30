import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';

class PosProductSurface extends StatelessWidget {
  const PosProductSurface({
    super.key,
    required this.strip,
    required this.media,
    required this.title,
    required this.price,
    required this.status,
    required this.options,
    required this.action,
    this.onTap,
  });

  final bool strip;
  final Widget media, title, price, status, options, action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (!strip) {
      return AppProductCard(
        uniform: true,
        quickAction: true,
        layout: ProductCardLayout.images,
        onTap: onTap,
        title: title,
        media: media,
        price: price,
        status: status,
        options: options,
        action: action,
      );
    }
    final gap = context.ui.spacing.sm;
    return AppCard(
      key: const ValueKey('pos.product.strip'),
      padding: AppSpacing.sm,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide = AppProductCard.horizontal(context, bounds.maxWidth);
          final identity = Row(
            children: [
              SizedBox.square(
                dimension: AppComponentSize.gridTileHeight.of(context) / 2,
                child: media,
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, price, status],
                ),
              ),
            ],
          );
          if (wide) {
            return Row(children: [
              Expanded(flex: 4, child: identity),
              SizedBox(width: gap),
              Expanded(flex: 3, child: options),
              SizedBox(width: gap),
              Expanded(flex: 2, child: action),
            ]);
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [identity, options, action],
          );
        },
      ),
    );
  }
}
