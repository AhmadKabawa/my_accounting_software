import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/sku_generator.dart';

void main() {
  test('SKU preview uses model-color-size and normalizes tokens', () {
    expect(
      ProductSkuGenerator.generate(
        modelCode: ' TS-01 ',
        colorCode: 'navy',
        sizeCode: 'XL',
      ),
      'TS01-NAVY-XL',
    );
  });

  test('SKU preview skips empty parts without stray separators', () {
    expect(
      ProductSkuGenerator.generate(
        modelCode: '',
        colorCode: ' navy ',
        sizeCode: '',
      ),
      'NAVY',
    );
    expect(
      ProductSkuGenerator.generate(
        modelCode: 'M-01',
        colorCode: '',
        sizeCode: 'XL',
      ),
      'M01-XL',
    );
    expect(
      ProductSkuGenerator.generate(modelCode: '', colorCode: '', sizeCode: ''),
      isEmpty,
    );
  });
}
