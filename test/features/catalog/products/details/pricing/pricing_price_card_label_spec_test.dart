import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_card_batch.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_card_label_spec.dart';

void main() {
  const card = PricingPriceCard(
    productName: 'قميص',
    sku: 'SKU-P',
    price: '125.50',
    currencyCode: 'SAR',
    barcode: '5901234123457',
    barcodeType: 'EAN13',
    secondPrice: '34.00',
    secondCurrencyCode: 'USD',
    fixedNonBase: true,
    originalAmount: '1550',
    originalCurrencyCode: 'SYP',
    fixedNonBaseLabel: 'Fixed',
    originalPriceLabel: 'Original',
  );

  test('maps price card fields to shared label elements', () {
    final spec = PricingPriceCardLabelSpec.from(card);
    final texts = spec.elements.whereType<LabelText>().toList();

    expect(texts.map((e) => e.text), containsAll([
      'قميص', 'SKU-P', '≈125.50 SAR', 'Fixed · Original: 1550 SYP', '34.00 USD',
    ]));
    expect(spec.elements.whereType<LabelBarcode>().single.value, '5901234123457');
    expect(texts.first.direction, LabelTextDirection.rtl);
    expect(texts.firstWhere((e) => e.text == 'SKU-P').direction, LabelTextDirection.ltr);
  });

  test('omits invalid barcode while preserving printable price information', () {
    const noBarcode = PricingPriceCard(
      productName: 'Item',
      sku: 'SKU-2',
      price: '10',
      currencyCode: 'SAR',
      barcode: 'invalid',
      barcodeType: 'EAN13',
    );
    final spec = PricingPriceCardLabelSpec.from(noBarcode);
    expect(spec.elements.whereType<LabelBarcode>(), isEmpty);
    expect(spec.elements.whereType<LabelText>().map((e) => e.text), contains('10 SAR'));
  });

  test('batch enforces copy and total limits', () {
    expect(
      () => PriceCardBatch(
        cards: const [card],
        copies: 51,
        size: PriceCardSize.mm50x30,
        layout: PriceCardLayout.roll,
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => PriceCardBatch(
        cards: List.filled(11, card),
        copies: 50,
        size: PriceCardSize.mm50x30,
        layout: PriceCardLayout.a4Grid,
      ).validate(),
      throwsArgumentError,
    );
  });
}
