import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/mapper/product_preview_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_image_url_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';

void main() {
  group('ProductPreviewMapper', () {
    test(
      'maps identity, composite colors, sizes, counts and sorted images',
      () {
        final data = ProductPreviewMapper.map(
          identity: IdentityPreviewSlice({
            'name': 'Aqua Suit',
            'model_code': 'AS-01',
            'brand_name': 'VAUDE',
            'product_type_name': 'Burkini',
          }),
          placement: const PlacementPreviewSlice(categoryName: 'Swimwear'),
          colors: ColorsPreviewSlice([
            {
              'key': 'id:31',
              'id': 31,
              'name': 'Black and white',
              'parts': [
                {
                  'part_name': 'Top',
                  'components': [
                    {'color_name': 'Black', 'hex': '#111111', 'percentage': 60},
                    {'color_name': 'White', 'hex': '#FFFFFF', 'percentage': 40},
                  ],
                },
              ],
            },
          ]),
          sizes: SizesPreviewSlice([
            {
              'size_id': 12,
              'name': 'L',
              'group_name': 'Adult',
              'sort_order': 1,
            },
            {
              'size_id': 11,
              'name': 'M',
              'group_name': 'Adult',
              'sort_order': 0,
            },
          ]),
          variants: VariantsPreviewSlice([
            {'is_active': true},
            {'is_active': false},
            {'is_active': true},
          ]),
          images: ImagesPreviewSlice([
            {
              'kind': 'product',
              'image_url': 'https://cdn.example.test/back.jpg',
              'image_type': 'back',
              'is_primary': false,
              'sort_order': 0,
            },
            {
              'kind': 'product',
              'image_url': 'https://cdn.example.test/front.jpg',
              'image_type': 'front',
              'is_primary': true,
              'sort_order': 3,
            },
            {
              'kind': 'color',
              'product_color_id': 31,
              'image_url': 'https://cdn.example.test/black.jpg',
              'image_type': 'detail',
              'is_primary': true,
              'sort_order': 0,
            },
          ]),
          barcodes: BarcodesPreviewSlice([
            {'is_active': true},
            {'is_active': false},
            {'is_active': true},
          ]),
          stepStatuses: const [
            StepStatusSlice(1, true, 0),
            StepStatusSlice(2, false, 2, source: 'placement'),
            StepStatusSlice(3, true, 0),
          ],
          status: ProductStatus.published,
          priceAccess: ProductPreviewPriceAccess.visible,
          fallbackVariantCount: 9,
        );

        expect(data.name, 'Aqua Suit');
        expect(data.modelCode, 'AS-01');
        expect(data.brandName, 'VAUDE');
        expect(data.categoryName, 'Swimwear');
        expect(data.productTypeName, 'Burkini');
        expect(data.status, ProductStatus.published);
        expect(data.productImages.map((image) => image.url), [
          'https://cdn.example.test/front.jpg',
          'https://cdn.example.test/back.jpg',
        ]);
        expect(data.hasColorsSnapshot, isTrue);
        expect(data.hasSizesSnapshot, isTrue);
        expect(data.colors.single.swatchHexes, ['#111111', '#FFFFFF']);
        expect(
          data.colors.single.partsSummary,
          'Top: Black (60%), White (40%)',
        );
        expect(
          data.colors.single.images.single.url,
          'https://cdn.example.test/black.jpg',
        );
        expect(data.sizeLabels, ['Adult · M', 'Adult · L']);
        expect(data.variantCount, 2);
        expect(data.barcodeCount, 2);
        expect(data.price, isNull);
        expect(data.priceAccess, ProductPreviewPriceAccess.visible);
        expect(data.completeness?.completedSteps, 2);
        expect(data.completeness?.totalSteps, 8);
        expect(data.completeness?.missingCount, 7);
      },
    );

    test(
      'uses the primary image path when the full image slice is not loaded',
      () {
        final data = ProductPreviewMapper.map(
          identity: IdentityPreviewSlice({'name': 'Preview'}),
          colors: null,
          sizes: null,
          variants: null,
          images: null,
          barcodes: null,
          stepStatuses: const [],
          status: ProductStatus.draft,
          priceAccess: ProductPreviewPriceAccess.restricted,
          primaryImagePath: 'products/7/front image.jpg',
          primaryImageIsPrimary: true,
        );

        expect(data.hasColorsSnapshot, isFalse);
        expect(data.hasSizesSnapshot, isFalse);
        expect(data.productImages, hasLength(1));
        expect(
          data.productImages.single.url,
          Uri.parse(AppConfig.baseUrl)
              .resolve(
                '/storage/v1/object/public/product-images/products/7/front%20image.jpg',
              )
              .toString(),
        );
        expect(data.productImages.single.isPrimary, isTrue);
      },
    );

    test('does not accept unsafe storage paths or unsupported URL schemes', () {
      expect(ProductImageUrlResolver.resolve('../secret.jpg'), isNull);
      expect(ProductImageUrlResolver.resolve('file:///tmp/image.jpg'), isNull);
      expect(
        ProductImageUrlResolver.resolve('https://images.example.test/a.jpg'),
        'https://images.example.test/a.jpg',
      );
    });
  });
}
