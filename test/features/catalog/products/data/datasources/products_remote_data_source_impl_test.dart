import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test(
    'search queries barcode ids and merges them into the product name/model OR',
    () async {
      final api = FakeCatalogApiClient()
        ..totalCount = 1
        ..rows = [
          {
            'id': 7,
            'name': 'Beach set',
            'model_code': 'BEACH-01',
            'status': 'published',
            'brands': {'name': 'VAUDE'},
            'product_types': {'name': 'Swimwear'},
            'product_categories': [
              {
                'is_primary': true,
                'categories': {'name': 'Swimwear'},
              },
            ],
            'product_variants': [
              {'product_id': 7, 'count': 4},
            ],
            'product_images': [
              {'image_url': 'products/7/beach.jpg', 'is_primary': true},
            ],
          },
        ];
      final source = ProductsRemoteDataSourceImpl(api);

      final result = await source.getProducts(
        const ProductListQuery(
          search: '590123',
          productTypeId: 3,
          brandId: 2,
          status: ProductStatusFilter.published,
        ),
      );

      expect(result, isA<ApiSuccess<PaginatedResult<ProductModel>>>());
      expect(api.requests, hasLength(2));
      expect(api.requests.first.path, '/rest/v1/barcodes');
      expect(api.requests.first.query['is_active'], 'eq.true');
      expect(
        api.requests.first.query['select'],
        'product_variants!inner(product_id)',
      );
      expect(api.requests.last.path, '/rest/v1/products');
      expect(api.requests.last.page, 1);
      expect(api.requests.last.limit, 25);
      expect(api.requests.last.query['or'], contains('id.in.(7)'));
      expect(api.requests.last.query['or'], contains('name.ilike.'));
      expect(api.requests.last.query['or'], contains('model_code.ilike.'));
      expect(api.requests.last.query['product_type_id'], 'eq.3');
      expect(api.requests.last.query['brand_id'], 'eq.2');
      expect(api.requests.last.query['status'], 'eq.published');
      final page = (result as ApiSuccess<PaginatedResult<ProductModel>>).data;
      expect(page.items.single, isA<ProductModel>());
      expect(page.items.single.variantCount, 4);
      expect(
        page.items.single.primaryImageUrl,
        contains(
          '/storage/v1/object/public/product-images/products/7/beach.jpg',
        ),
      );
    },
  );

  test('does not make a barcode request when search is blank', () async {
    final api = FakeCatalogApiClient()
      ..totalCount = 0
      ..rows = [];
    await ProductsRemoteDataSourceImpl(
      api,
    ).getProducts(const ProductListQuery());
    expect(api.requests, hasLength(1));
    expect(api.requests.single.path, '/rest/v1/products');
  });
}
