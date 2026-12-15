import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_document.dart';

void main() {
  const card = PricingPriceCard(
    productName: 'قميص عربي',
    sku: 'SKU-123',
    price: '125.50',
    currencyCode: 'SAR',
    colorName: 'أزرق',
    sizeName: 'L',
    barcode: '5901234123457',
    barcodeType: 'EAN13',
    secondPrice: '34.00',
    secondCurrencyCode: 'USD',
  );

  test('batch enforces copy and total card limits', () {
    expect(() => PriceCardBatch(cards: [card], copies: 51, size: PriceCardSize.mm50x30, layout: PriceCardLayout.thermalPage).validate(), throwsArgumentError);
    expect(() => PriceCardBatch(cards: List.filled(11, card), copies: 50, size: PriceCardSize.mm50x30, layout: PriceCardLayout.a4Grid).validate(), throwsArgumentError);
    expect(PriceCardBatch(cards: [card], copies: 50, size: PriceCardSize.mm50x30, layout: PriceCardLayout.thermalPage).totalCards, 50);
  });

  test('thermal HTML renders both physical sizes and keeps SKU LTR', () {
    for (final size in PriceCardSize.values) {
      final html = PricingPriceCardsDocument(batch: PriceCardBatch(cards: [card], copies: 1, size: size, layout: PriceCardLayout.thermalPage)).renderHtml();
      expect(html, contains('SKU-123'));
      expect(html, contains('dir="ltr"'));
      expect(html, contains('125.50 SAR'));
      expect(html, contains('34.00 USD'));
    }
  });

  test('compact worst-case card reserves space for both prices and barcode', () {
    const worstCase = PricingPriceCard(
      productName: 'قميص قطني فاخر طويل الاسم بتفاصيل تطريز متعددة',
      sku: 'SKU-LONG-2026-001',
      colorName: 'أزرق داكن / رمادي فضي / أبيض عاجي',
      sizeName: 'XXXL',
      barcode: '5901234123457',
      barcodeType: 'EAN13',
      price: '125,999.99',
      currencyCode: 'SAR',
      secondPrice: '34,999.50',
      secondCurrencyCode: 'USD',
    );
    final html = PricingPriceCardsDocument(
      batch: PriceCardBatch(
        cards: [worstCase],
        copies: 1,
        size: PriceCardSize.mm50x30,
        layout: PriceCardLayout.thermalPage,
      ),
    ).renderHtml();
    expect(html, contains('125,999.99 SAR'));
    expect(html, contains('34,999.50 USD'));
    expect(html, contains('5901234123457'));
    expect(html, contains('font-size:7pt'));
    expect(html, contains('height:4.5mm'));
    expect(html, contains('white-space:nowrap'));
    expect(html, contains('flex-shrink:0'));
    expect(html, contains('flex:1 1 4.5mm'));
    expect(html, contains('.price-row{'));
  });

  test('A4 layout expands copies for both card sizes and renders RTL grid', () {
    for (final size in PriceCardSize.values) {
      final batch = PriceCardBatch(
        cards: [card],
        copies: 3,
        size: size,
        layout: PriceCardLayout.a4Grid,
      );
      final html = PricingPriceCardsDocument(batch: batch).renderHtml();
      expect(batch.expandedCards, hasLength(3));
      expect(html, contains('A4 portrait'));
      expect(html, contains('card-grid'));
      expect(html, contains('dir="rtl"'));
    }
  });


  test('fixed non-base prices print approximate base value and original currency', () {
    const fixedCard = PricingPriceCard(
      productName: 'T-shirt',
      sku: 'TSH-001',
      price: '10.00',
      currencyCode: 'USD',
      fixedNonBase: true,
      originalAmount: '1550',
      originalCurrencyCode: 'SYP',
      fixedNonBaseLabel: 'Fixed in non-base currency',
      originalPriceLabel: 'Original price',
    );
    final html = PricingPriceCardsDocument(
      batch: PriceCardBatch(
        cards: [fixedCard],
        copies: 1,
        size: PriceCardSize.mm70x50,
        layout: PriceCardLayout.thermalPage,
      ),
    ).renderHtml();
    expect(html, contains('≈10.00 USD'));
    expect(html, contains('Fixed in non-base currency'));
    expect(html, contains('Original price'));
    expect(html, contains('1550 SYP'));
  });

  test('missing barcode does not prevent rendering the price card', () {
    const noBarcode = PricingPriceCard(productName: 'منتج', sku: 'A-1', price: '10', currencyCode: 'SAR');
    final html = PricingPriceCardsDocument(batch: PriceCardBatch(cards: [noBarcode], copies: 1, size: PriceCardSize.mm50x30, layout: PriceCardLayout.thermalPage)).renderHtml();
    expect(html, contains('10 SAR'));
    expect(html, isNot(contains('<div class="barcode-value"')));
  });
}

extension on PricingPriceCardsDocument {
  String renderHtml() => (render(PrintFormat.html) as HtmlPrintPayload).html;
}
