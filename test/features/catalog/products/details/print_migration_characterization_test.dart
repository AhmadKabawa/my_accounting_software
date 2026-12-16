import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_document.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_document.dart';

void main() {
  test('legacy barcode labels preserve caption, SKU direction and metadata', () {
    final document = BarcodeLabelDocument(
      labels: const [
        BarcodeLabel(
          barcode: 'CODE128-A',
          barcodeType: 'CODE128',
          sku: 'SKU-A',
          productName: 'قميص',
          colorName: 'أزرق',
          sizeName: 'M',
        ),
      ],
    );
    final html = (document.render(PrintFormat.html) as HtmlPrintPayload).html;

    expect(html, contains('CODE128-A'));
    expect(html, contains('SKU-A'));
    expect(html, contains('قميص'));
    expect(html, contains('أزرق'));
    expect(html, contains('M'));
    expect(html, contains('dir="ltr"'));
  });

  test('legacy pricing cards preserve both prices and selected media layout', () {
    const card = PricingPriceCard(
      productName: 'قميص',
      sku: 'SKU-P',
      price: '125.50',
      currencyCode: 'SAR',
      barcode: '5901234123457',
      barcodeType: 'EAN13',
      secondPrice: '34.00',
      secondCurrencyCode: 'USD',
    );
    final document = PricingPriceCardsDocument(
      batch: PriceCardBatch(
        cards: const [card],
        copies: 2,
        size: PriceCardSize.mm50x30,
        layout: PriceCardLayout.a4Grid,
      ),
    );
    final html = (document.render(PrintFormat.html) as HtmlPrintPayload).html;

    expect(html, contains('125.50 SAR'));
    expect(html, contains('34.00 USD'));
    expect(html, contains('5901234123457'));
    expect(html, contains('A4 portrait'));
    expect(document.batch.expandedCards, hasLength(2));
  });
}
