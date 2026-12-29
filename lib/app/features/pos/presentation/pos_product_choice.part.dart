part of 'pos_catalog_product_tile.dart';

extension _ProductChoice on _ProductTileState {
  Future<void> _openChoices() async {
    if (!c.editable || adding) return;
    final basket = c.basket!;
    final added = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: ctx.ui.padding.all(AppSpacing.sm),
        child: SizedBox(
          width: AppComponentSize.detailsPanelWidth.of(ctx),
          child: SingleChildScrollView(
            child: PosCatalogProductTile(
              controller: c,
              item: widget.item,
              view: PosCatalogView.compact,
              expanded: true,
              popup: true,
              favorite: widget.favorite,
              onFavorite: widget.onFavorite,
              onAdded: () {
                if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true)
                  Navigator.pop(ctx, true);
              },
            ),
          ),
        ),
      ),
    );
    if (mounted && added == true && c.inScope && c.basket?.uuid == basket.uuid)
      widget.onAdded();
  }

  Widget _cover(BuildContext context) {
    final item = widget.item;
    final colors = Theme.of(context).colorScheme;
    final empty = item.available.sign <= 0;
    final open = c.editable ? _openChoices : null;
    final price = item.priceMin;
    final image = item.image;
    final qty = c.basket!.lines
        .where((l) => l.variant.productId == item.productId)
        .fold(Decimal.zero, (sum, l) => sum + l.quantity);
    return AppProductCard(
      layout: switch (widget.view) {
        PosCatalogView.images => ProductCardLayout.images,
        PosCatalogView.compact => ProductCardLayout.compact,
        PosCatalogView.list => ProductCardLayout.list,
      },
      onTap: open,
      title: Tooltip(
        message: item.name,
        child: AppText.raw(
          item.name,
          type: AppTextType.titleMedium,
          maxLines: 2,
          useEllipsis: true,
        ),
      ),
      media: ColoredBox(
        color: colors.surfaceContainerLow,
        child: image != null && image.isNotEmpty
            ? AppImage.network(
                image,
                semanticsLabel: item.name,
                fit: BoxFit.contain,
              )
            : const Center(
                child: AppIcon(AppIcons.image, size: AppIconSize.lg),
              ),
      ),
      accessory: AppIconButton(
        widget.favorite ? AppIcons.star : AppIcons.starOutline,
        tooltipKey: PosKeys.favorites,
        onPressed: widget.onFavorite,
        size: AppButtonSize.small,
      ),
      price: Wrap(
        spacing: context.ui.spacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (price != null && item.priceMax != null && item.priceMax != price)
            const AppText(
              PosCounterKeys.fromPrice,
              type: AppTextType.bodySmall,
            ),
          if (price != null)
            posMoney(c, Money(price, c.basket!.currency))
          else
            const AppText(PosKeys.noPrice),
        ],
      ),
      status: AppText.raw(
        [
          empty
              ? PosKeys.soldOutHere.tr(context: context)
              : PosKeys.availableCount.tr(
                  context: context,
                  namedArgs: {'count': item.available.toString()},
                ),
          if (qty.sign > 0)
            PosKeys.inBasketCount.tr(
              context: context,
              namedArgs: {'count': qty.toString()},
            ),
        ].join(' · '),
        color: empty ? colors.error : colors.primary,
        type: AppTextType.bodySmall,
      ),
      action: AppButton(
        PosCounterKeys.choose,
        size: AppButtonSize.small,
        icon: AppIcons.expand,
        key: ValueKey('pos.choose.${item.productId}'),
        expand: true,
        onPressed: open,
        variant: AppButtonVariant.secondary,
      ),
    );
  }
}
