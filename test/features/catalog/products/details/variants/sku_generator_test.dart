import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/sku_generator.dart';

void main() {
  test('SKU preview uses model-color-size and stable missing tokens', () {
    expect(
      ProductSkuGenerator.generate(
        modelCode: ' TS-01 ',
        colorCode: 'navy',
        sizeCode: 'XL',
      ),
      'TS01-NAVY-XL',
    );
    expect(
      ProductSkuGenerator.generate(modelCode: '', colorCode: '', sizeCode: ''),
      'X-X-X',
    );
  });
}
