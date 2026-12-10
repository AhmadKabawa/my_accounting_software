import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/features/catalog/products/data/mappers/product_image_url_resolver.dart';

void main() {
  test(
    'resolves product object paths against the public product-images bucket',
    () {
      expect(
        ProductImageUrlResolver.resolve('products/7/beach photo.webp'),
        '${AppConfig.baseUrl}/storage/v1/object/public/product-images/products/7/beach%20photo.webp',
      );
    },
  );

  test('keeps already-public image URLs unchanged', () {
    const url = 'https://cdn.example.test/products/beach.webp';
    expect(ProductImageUrlResolver.resolve(url), url);
  });

  test('rejects unsafe paths and unsupported URL schemes', () {
    expect(ProductImageUrlResolver.resolve('../secret.jpg'), isNull);
    expect(ProductImageUrlResolver.resolve('file:///tmp/image.jpg'), isNull);
  });

  test('returns null for an absent image', () {
    expect(ProductImageUrlResolver.resolve(null), isNull);
    expect(ProductImageUrlResolver.resolve('  '), isNull);
  });
}
