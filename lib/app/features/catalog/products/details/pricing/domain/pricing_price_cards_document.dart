import 'package:barcode/barcode.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

enum PriceCardSize { mm50x30, mm70x50 }
enum PriceCardLayout { thermalPage, a4Grid, roll }

const _barcodeSvgWidth = 360.0;
const _barcodeSvgHeight = 110.0;
const _a4MarginMm = 8;
const _a4GapMm = 4;
const _cardPaddingMm = 2;
const _cardBorderMm = 0.2;
const _priceGapMm = 3;
const _zeroCss = 0;
const _a4Columns = 2;
const _gridFraction = 1;
const _percent100 = 100;
const _oneCss = 1;
const _compactLineHeight = 1.05;
const _compactVariantMaxLines = 2.1;
const _standardPriceLineHeight = 1.1;

/// Immutable print data; deliberately independent of product presentation widgets.
final class PricingPriceCard {
  const PricingPriceCard({
    required this.productName,
    required this.sku,
    required this.price,
    required this.currencyCode,
    this.colorName,
    this.sizeName,
    this.barcode,
    this.barcodeType,
    this.secondPrice,
    this.secondCurrencyCode,
    this.fixedNonBase = false,
    this.originalAmount,
    this.originalCurrencyCode,
    this.fixedNonBaseLabel,
    this.originalPriceLabel,
    this.secondFixedNonBase = false,
    this.secondOriginalAmount,
    this.secondOriginalCurrencyCode,
  });
  final String productName, sku, price, currencyCode;
  final String? colorName, sizeName, barcode, barcodeType;
  final String? secondPrice, secondCurrencyCode;
  final bool fixedNonBase, secondFixedNonBase;
  final String? originalAmount, originalCurrencyCode, fixedNonBaseLabel, originalPriceLabel;
  final String? secondOriginalAmount, secondOriginalCurrencyCode;
  bool get hasBarcode => (barcode?.trim().isNotEmpty ?? false) &&
      (barcodeType?.trim().isNotEmpty ?? false);
}

final class PriceCardBatch {
  const PriceCardBatch({
    required this.cards,
    required this.copies,
    required this.size,
    required this.layout,
  });
  final List<PricingPriceCard> cards;
  final int copies;
  final PriceCardSize size;
  final PriceCardLayout layout;

  int get totalCards => cards.length * copies;
  List<PricingPriceCard> get expandedCards => [
    for (final card in cards)
      for (var copy = 0; copy < copies; copy++) card,
  ];

  void validate() {
    if (copies < 1 || copies > 50) {
      throw ArgumentError.value(copies, 'copies', 'Copies must be between 1 and 50.');
    }
    if (cards.isEmpty || totalCards > 500) {
      throw ArgumentError.value(totalCards, 'totalCards', 'A batch must contain 1..500 cards.');
    }
  }
}

final class PricingPriceCardsDocument implements PrintableDocument {
  const PricingPriceCardsDocument({required this.batch});
  final PriceCardBatch batch;

  @override
  String get title => 'Pricing cards';

  double get _width => batch.size == PriceCardSize.mm50x30 ? 50.0 : 70.0;
  double get _height => batch.size == PriceCardSize.mm50x30 ? 30.0 : 50.0;

  @override
  PaperSpec get paper => batch.layout != PriceCardLayout.a4Grid
      ? PaperSpec.custom(widthMm: _width, heightMm: _height)
      : const PaperSpec.a4();

  @override
  List<PrintFormat> get supportedFormats => const [PrintFormat.html];

  @override
  PrintPayload render(PrintFormat format) {
    if (format != PrintFormat.html) {
      throw UnsupportedError('Pricing cards only render as HTML.');
    }
    batch.validate();
    final cards = batch.layout == PriceCardLayout.a4Grid
        ? batch.expandedCards
        : batch.cards;
    final cardHtml = cards.map(_renderCard).join();
    final bodyMarkup = batch.layout == PriceCardLayout.a4Grid
        ? '<main class="card-grid">$cardHtml</main>'
        : cardHtml;
    final compact = batch.size == PriceCardSize.mm50x30;
    final nameFontPt = compact ? 7 : 10;
    final variantFontPt = compact ? 5.5 : 8;
    final skuFontPt = compact ? 5.5 : 7;
    final barcodeHeightMm = compact ? 4.5 : 9;
    final barcodeValueFontPt = compact ? 5 : 6.5;
    final priceFontPt = compact ? 9 : 12;
    final secondPriceFontPt = compact ? 7 : 9;
    final pageCss = batch.layout == PriceCardLayout.thermalPage
        ? '@page{size:${_width}mm ${_height}mm;margin:${_zeroCss};} .price-card{width:${_width}mm;height:${_height}mm;break-after:page;page-break-after:always;} .price-card:last-child{break-after:auto;page-break-after:auto;}'
        : '@page{size:A4 portrait;margin:${_a4MarginMm}mm;} .card-grid{display:grid;grid-template-columns:repeat(${_a4Columns},${_gridFraction}fr);grid-auto-rows:minmax(${_zeroCss},${_gridFraction}fr);gap:${_a4GapMm}mm;} .price-card{width:auto;height:auto;min-height:${_height}mm;break-inside:avoid;}';
    return HtmlPrintPayload('''<!doctype html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>$title</title>
<style>
$pageCss
*{box-sizing:border-box}html,body{margin:${_zeroCss};padding:${_zeroCss}}
body{font-family:Tahoma,Arial,sans-serif}
.card-grid{display:grid}
 .price-card{padding:${compact ? 1 : _cardPaddingMm}mm;border:${_cardBorderMm}mm solid #777;overflow:hidden;text-align:center;display:flex;flex-direction:column;justify-content:space-between;gap:0;min-height:0}
.product-name{flex:0 1 auto;min-height:0;font-size:${nameFontPt}pt;line-height:${_compactLineHeight};font-weight:700;direction:rtl;overflow-wrap:anywhere;max-height:${_compactVariantMaxLines}em;overflow:hidden}
.variant{flex:0 1 auto;min-height:0;font-size:${variantFontPt}pt;line-height:${_compactLineHeight};direction:rtl;overflow-wrap:anywhere;max-height:${_compactVariantMaxLines}em;overflow:hidden}
.sku,.barcode-value,.price-value{direction:ltr;unicode-bidi:isolate;font-family:Arial,sans-serif}.sku{flex:0 1 auto;min-height:0;font-size:${skuFontPt}pt;line-height:${_compactLineHeight}}
.barcode{height:${barcodeHeightMm}mm;max-height:${barcodeHeightMm}mm;flex:1 1 ${barcodeHeightMm}mm;min-height:0;display:flex;justify-content:center;align-items:center;direction:ltr}.barcode-value{flex:0 1 auto;min-height:0;font-size:${barcodeValueFontPt}pt;line-height:${_oneCss}}
.barcode svg{max-width:${_percent100}%;max-height:${_percent100}%}
.fixed-note{font-size:${compact ? 4.5 : 6}pt;line-height:${_compactLineHeight};font-weight:400;white-space:normal;overflow-wrap:anywhere}.price-row{display:flex;justify-content:center;gap:${compact ? 1 : _priceGapMm}mm;font-weight:700;font-size:${priceFontPt}pt;line-height:${_standardPriceLineHeight};flex:0 0 auto;flex-shrink:0;white-space:nowrap}
.second-price{font-size:${secondPriceFontPt}pt}
</style></head><body>
$bodyMarkup
</body></html>''');
  }

  String _renderCard(PricingPriceCard card) {
    final barcodeSvg = _barcodeSvg(card);
    final variant = [card.colorName, card.sizeName]
        .where((value) => value != null && value.trim().isNotEmpty)
        .join(' / ');
    return '<article class="price-card">'
        '<div class="product-name" dir="rtl">${_escape(card.productName)}</div>'
        '${variant.isEmpty ? '' : '<div class="variant" dir="rtl">${_escape(variant)}</div>'}'
        '<div class="sku" dir="ltr">${_escape(card.sku)}</div>'
        '${barcodeSvg == null ? '' : '<div class="barcode">$barcodeSvg</div><div class="barcode-value" dir="ltr">${_escape(card.barcode!)}</div>'}'
        '<div class="price-row"><span class="price-value" dir="ltr">${card.fixedNonBase ? '≈' : ''}${_escape(card.price)} ${_escape(card.currencyCode)}</span></div>'
        '${card.fixedNonBase && card.originalAmount != null && card.originalCurrencyCode != null ? '<div class="fixed-note">${_escape(card.fixedNonBaseLabel ?? '')} · ${_escape(card.originalPriceLabel ?? '')}: <span class="price-value">${_escape(card.originalAmount!)} ${_escape(card.originalCurrencyCode!)}</span></div>' : ''}'
        '${card.secondPrice == null || card.secondCurrencyCode == null ? '' : '<div class="price-row second-price"><span class="price-value" dir="ltr">${card.secondFixedNonBase ? '≈' : ''}${_escape(card.secondPrice!)} ${_escape(card.secondCurrencyCode!)}</span></div>'}'
        '${card.secondFixedNonBase && card.secondOriginalAmount != null && card.secondOriginalCurrencyCode != null ? '<div class="fixed-note">${_escape(card.fixedNonBaseLabel ?? '')} · ${_escape(card.originalPriceLabel ?? '')}: <span class="price-value">${_escape(card.secondOriginalAmount!)} ${_escape(card.secondOriginalCurrencyCode!)}</span></div>' : ''}'
        '</article>';
  }

  String? _barcodeSvg(PricingPriceCard card) {
    if (!card.hasBarcode) return null;
    try {
      final barcode = switch (card.barcodeType!.toUpperCase()) {
        'EAN13' => Barcode.ean13(),
        'EAN8' => Barcode.ean8(),
        'UPC' || 'UPCA' => Barcode.upcA(),
        'UPCE' => Barcode.upcE(),
        'CODE128' => Barcode.code128(),
        'CODE39' => Barcode.code39(),
        'ITF14' => Barcode.itf14(),
        _ => null,
      };
      if (barcode == null || !barcode.isValid(card.barcode!)) return null;
      return barcode.toSvg(card.barcode!, width: _barcodeSvgWidth, height: _barcodeSvgHeight, drawText: false, fullSvg: true);
    } catch (_) {
      return null;
    }
  }
}

String _escape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
