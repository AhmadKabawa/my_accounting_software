import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/sku/domain/product_sku_generator.dart';

void main() {
  test('SKU preview uses model-color-size and normalizes tokens', () {
    final draft = ProductSkuDraft(
      modelCode: ' TS-01 ',
      colorCode: 'navy',
      sizeCode: 'XL',
    );

    expect(draft.generatedSku, 'TS01-NAVY-XL');
    expect(draft.manualSku, 'TS01-NAVY-XL');
  });

  test('manual SKU override survives later color and size changes', () {
    final draft = ProductSkuDraft(
      modelCode: 'TS-01',
      colorCode: 'navy',
      sizeCode: 'XL',
    );
    draft.updateManualSku('VAUDE-CUSTOM');

    draft.updateParts(colorCode: 'black', sizeCode: '2XL');

    expect(draft.generatedSku, 'TS01-BLACK-2XL');
    expect(draft.manualSku, 'VAUDE-CUSTOM');
    expect(draft.hasManualOverride, isTrue);
  });

  test('clearing a manual override restores the live generated SKU', () {
    final draft = ProductSkuDraft(
      modelCode: 'M01',
      colorCode: 'BLACK',
      sizeCode: 'L',
    );
    draft.updateManualSku('CUSTOM');
    draft.updateManualSku('');

    expect(draft.hasManualOverride, isFalse);
    expect(draft.manualSku, 'M01-BLACK-L');
  });

  test('variant SKU uses stable identities when catalog codes are missing', () {
    expect(
      ProductSkuGenerator.generateVariant(
        productId: 42,
        modelCode: '',
        colorCode: null,
        colorIdentity: '81',
        colorOrdinal: null,
        sizeCode: null,
        sizeId: 12,
      ),
      'P42-C81-S12',
    );
    expect(
      ProductSkuGenerator.generateVariant(
        productId: 42,
        modelCode: 'M-01',
        colorCode: null,
        colorIdentity: null,
        colorOrdinal: null,
        sizeCode: null,
        sizeId: null,
      ),
      'M01-NC-NS',
    );
    expect(
      ProductSkuGenerator.generateVariant(
        productId: 42,
        modelCode: 'M-01',
        colorCode: ' navy ',
        colorIdentity: '81',
        colorOrdinal: null,
        sizeCode: 'XL',
        sizeId: 12,
      ),
      'M01-NAVY-XL',
    );
  });

  test('SKU generation uses stable X tokens for missing parts', () {
    expect(
      ProductSkuGenerator.generate(
        modelCode: '',
        colorCode: ' navy ',
        sizeCode: '',
      ),
      'X-NAVY-X',
    );
    expect(
      ProductSkuGenerator.generate(
        modelCode: 'M-01',
        colorCode: '',
        sizeCode: 'XL',
      ),
      'M01-X-XL',
    );
    expect(
      ProductSkuGenerator.generate(modelCode: '', colorCode: '', sizeCode: ''),
      'X-X-X',
    );
  });
  test('keeps component separators in composite color codes', () {
    expect(
      ProductSkuGenerator.generateVariant(
        productId: 7,
        modelCode: 'TS-01',
        colorCode: 'RED*BLUE',
        colorIdentity: '88',
        colorOrdinal: 1,
        sizeCode: 'L',
        sizeId: 3,
      ),
      'TS01-RED*BLUE-L',
    );
  });

  test('uses identifiers when tokens contain no Latin letters or digits', () {
    expect(
      ProductSkuGenerator.generateVariant(
        productId: 42,
        modelCode: 'موديل',
        colorCode: 'أزرق',
        colorIdentity: '81',
        colorOrdinal: 3,
        sizeCode: 'كبير',
        sizeId: 12,
      ),
      'P42-C81-S12',
    );
  });

  test(
    'uses color ordinal for an unsaved color without leaking its temp id',
    () {
      expect(
        ProductSkuGenerator.generateVariant(
          productId: 42,
          modelCode: 'M-01',
          colorCode: null,
          colorIdentity: null,
          colorOrdinal: 2,
          sizeCode: 'XL',
          sizeId: 12,
        ),
        'M01-C2-XL',
      );
    },
  );
}
