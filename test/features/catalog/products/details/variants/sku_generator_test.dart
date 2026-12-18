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

  test(
    'each variant input generates its own SKU without shared-value leakage',
    () {
      final redSmall = ProductSkuGenerator.generate(
        modelCode: 'TS-01',
        colorCode: 'RED',
        sizeCode: 'S',
      );
      final blueLarge = ProductSkuGenerator.generate(
        modelCode: 'TS-01',
        colorCode: 'BLUE',
        sizeCode: 'L',
      );

      expect(redSmall, 'TS01-RED-S');
      expect(blueLarge, 'TS01-BLUE-L');
      expect(redSmall, isNot(blueLarge));
    },
  );

  test('repeated variant input is deterministic and does not add suffixes', () {
    String generateVariant() => ProductSkuGenerator.generate(
      modelCode: 'TS-01',
      colorCode: 'RED',
      sizeCode: 'S',
    );

    expect(generateVariant(), 'TS01-RED-S');
    expect(generateVariant(), generateVariant());
  });

  test('changing only one variant part changes only that SKU part', () {
    final before = ProductSkuGenerator.generate(
      modelCode: 'TS-01',
      colorCode: 'RED',
      sizeCode: 'S',
    );
    final after = ProductSkuGenerator.generate(
      modelCode: 'TS-01',
      colorCode: 'RED',
      sizeCode: 'M',
    );

    expect(before.split('-'), ['TS01', 'RED', 'S']);
    expect(after.split('-'), ['TS01', 'RED', 'M']);
  });
}
