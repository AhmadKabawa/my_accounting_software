import 'package:accounting_software/app/core/platform/print/print.dart';

import 'pricing_price_cards_document.dart';

/// Maps a price-card value object to the shared print pipeline contract.
final class PricingPriceCardLabelSpec {
  const PricingPriceCardLabelSpec._();

  static LabelSpec from(PricingPriceCard card) {
    final elements = <LabelElement>[
      LabelText(
        text: card.productName,
        role: LabelTextRole.title,
        direction: LabelTextDirection.rtl,
        bold: true,
      ),
      if (card.colorName?.trim().isNotEmpty ?? false)
        LabelText(
          text: card.colorName!.trim(),
          role: LabelTextRole.subtitle,
          direction: LabelTextDirection.rtl,
        ),
      if (card.sizeName?.trim().isNotEmpty ?? false)
        LabelText(
          text: card.sizeName!.trim(),
          role: LabelTextRole.subtitle,
          direction: LabelTextDirection.rtl,
        ),
      LabelText(
        text: card.sku,
        role: LabelTextRole.code,
        direction: LabelTextDirection.ltr,
      ),
    ];
    final symbology = BarcodeSymbology.tryParse(card.barcodeType ?? '');
    if (symbology != null &&
        card.barcode != null &&
        symbology.isValid(card.barcode!)) {
      elements.add(LabelBarcode(
        value: card.barcode!,
        symbology: symbology,
        showValue: true,
      ));
    }
    elements.add(LabelText(
      text: '${card.fixedNonBase ? '≈' : ''}${card.price} ${card.currencyCode}',
      role: LabelTextRole.price,
      direction: LabelTextDirection.ltr,
      bold: true,
    ));
    if (card.fixedNonBase &&
        card.originalAmount != null &&
        card.originalCurrencyCode != null) {
      elements.add(LabelText(
        text: '${card.fixedNonBaseLabel ?? ''} · ${card.originalPriceLabel ?? ''}: ${card.originalAmount} ${card.originalCurrencyCode}',
        role: LabelTextRole.note,
        direction: LabelTextDirection.auto,
      ));
    }
    if (card.secondPrice != null && card.secondCurrencyCode != null) {
      elements.add(LabelText(
        text: '${card.secondFixedNonBase ? '≈' : ''}${card.secondPrice} ${card.secondCurrencyCode}',
        role: LabelTextRole.price,
        direction: LabelTextDirection.ltr,
        bold: true,
      ));
    }
    if (card.secondFixedNonBase &&
        card.secondOriginalAmount != null &&
        card.secondOriginalCurrencyCode != null) {
      elements.add(LabelText(
        text: '${card.fixedNonBaseLabel ?? ''} · ${card.originalPriceLabel ?? ''}: ${card.secondOriginalAmount} ${card.secondOriginalCurrencyCode}',
        role: LabelTextRole.note,
        direction: LabelTextDirection.auto,
      ));
    }
    return LabelSpec(elements: elements);
  }
}
