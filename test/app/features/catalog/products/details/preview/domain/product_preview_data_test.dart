import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';

void main() {
  group('ProductPreviewImageType.parse', () {
    test('maps backend values', () {
      expect(
        ProductPreviewImageType.parse('front'),
        ProductPreviewImageType.front,
      );
      expect(
        ProductPreviewImageType.parse('fabric'),
        ProductPreviewImageType.fabric,
      );
    });

    test('falls back to other for null or unknown values', () {
      expect(
        ProductPreviewImageType.parse(null),
        ProductPreviewImageType.other,
      );
      expect(ProductPreviewImageType.parse('x'), ProductPreviewImageType.other);
    });
  });

  group('ProductPreviewCompleteness', () {
    test('ratio is safe for a zero total', () {
      const value = ProductPreviewCompleteness(
        completedSteps: 0,
        totalSteps: 0,
        missingCount: 0,
      );
      expect(value.ratio, 0);
      expect(value.isComplete, isFalse);
    });

    test('ratio is clamped to 1', () {
      const value = ProductPreviewCompleteness(
        completedSteps: 9,
        totalSteps: 5,
        missingCount: 0,
      );
      expect(value.ratio, 1);
      expect(value.isComplete, isTrue);
    });

    test('is not complete while items are missing', () {
      const value = ProductPreviewCompleteness(
        completedSteps: 5,
        totalSteps: 5,
        missingCount: 2,
      );
      expect(value.isComplete, isFalse);
    });
  });

  group('ProductPreviewColor', () {
    test('is composite only with more than one swatch', () {
      expect(
        const ProductPreviewColor(
          key: 'id:1',
          name: 'a',
          swatchHexes: ['#fff'],
        ).isComposite,
        isFalse,
      );
      expect(
        const ProductPreviewColor(
          key: 'id:2',
          name: 'b',
          swatchHexes: ['#fff', '#000'],
        ).isComposite,
        isTrue,
      );
    });
  });

  test('price access defaults to restricted', () {
    const data = ProductPreviewData(name: 'p', status: ProductStatus.draft);
    expect(data.priceAccess, ProductPreviewPriceAccess.restricted);
  });
}
