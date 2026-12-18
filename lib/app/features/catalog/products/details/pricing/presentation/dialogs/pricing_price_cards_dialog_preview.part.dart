part of 'pricing_price_cards_dialog.dart';

const _compactPriceCardAspectRatio = 50 / 30;
const _standardPriceCardAspectRatio = 70 / 50;

extension _PriceCardPreview on _PricingPriceCardsDialogState {
  Widget _preview(
    BuildContext context,
    PricingPriceCard card,
    String productName,
  ) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: SizedBox(
      width: context.ui.size.width(AppComponentSize.tableColumnPrimaryMin),
      child: AspectRatio(
        aspectRatio: _cardSize == PriceCardSize.mm50x30
            ? _compactPriceCardAspectRatio
            : _standardPriceCardAspectRatio,
        child: AppCard(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AppText.raw(
                  productName,
                  type: AppTextType.titleSmall,
                  maxLines: 2,
                ),
                AppText.raw(
                  '${card.colorName ?? ''} · ${card.sizeName ?? ''} · ${card.sku}',
                ),
                if (card.barcode != null) AppText.raw(card.barcode!),
                AppText.raw(
                  '${card.fixedNonBase ? '≈' : ''}${card.price} ${card.currencyCode}',
                  type: AppTextType.titleMedium,
                ),
                if (card.fixedNonBase &&
                    card.originalAmount != null &&
                    card.originalCurrencyCode != null) ...[
                  AppText.raw(widget.fixedNonBaseLabel),
                  AppText.raw(
                    '${widget.originalPriceLabel}: ${card.originalAmount} ${card.originalCurrencyCode}',
                  ),
                ],
                if (card.secondPrice != null)
                  AppText.raw(
                    '${card.secondFixedNonBase ? '≈' : ''}${card.secondPrice} ${card.secondCurrencyCode}',
                    type: AppTextType.bodyMedium,
                  ),
                if (card.secondFixedNonBase &&
                    card.secondOriginalAmount != null &&
                    card.secondOriginalCurrencyCode != null) ...[
                  AppText.raw(widget.fixedNonBaseLabel),
                  AppText.raw(
                    '${widget.originalPriceLabel}: ${card.secondOriginalAmount} ${card.secondOriginalCurrencyCode}',
                  ),
                ],
                AppText.raw(
                  '${_cardSize == PriceCardSize.mm50x30 ? '50 × 30 mm' : '70 × 50 mm'} · ${_layout == PriceCardLayout.a4Grid
                      ? widget.a4Label
                      : _layout == PriceCardLayout.roll
                      ? ProductPricingKeys.priceCardsRoll.tr(context: context)
                      : widget.thermalLabel}',
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
