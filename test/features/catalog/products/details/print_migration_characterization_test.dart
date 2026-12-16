import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_card_batch.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_card_label_spec.dart';

void main() {
  test('barcode and pricing features share the renderer-neutral LabelSpec contract', () {
    final barcode = BarcodeLabelSpec.from(const BarcodeLabel(
      barcode: 'CODE128-A',
      barcodeType: 'CODE128',
      sku: 'SKU-A',
      productName: 'قميص',
    ));
    const priceCard = PricingPriceCard(
      productName: 'قميص',
      sku: 'SKU-P',
      price: '125.50',
      currencyCode: 'SAR',
      barcode: '5901234123457',
      barcodeType: 'EAN13',
      secondPrice: '34.00',
      secondCurrencyCode: 'USD',
    );

    expect(barcode, isA<LabelSpec>());
    expect(PricingPriceCardLabelSpec.from(priceCard), isA<LabelSpec>());
    expect(barcode!.elements.whereType<LabelBarcode>().single.value, 'CODE128-A');
    expect(
      PricingPriceCardLabelSpec.from(priceCard).elements.whereType<LabelText>()
          .map((element) => element.text),
      containsAll(['125.50 SAR', '34.00 USD']),
    );
  });
}
