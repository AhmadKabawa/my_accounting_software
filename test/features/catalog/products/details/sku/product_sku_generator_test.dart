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

  test('SKU generation skips empty parts without stray separators', () {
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
