import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/product_types/data/datasources/product_type_links_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/product_types/data/product_type_links_endpoints.dart';
import '../../support/fake_catalog_api_client.dart';

void main() {
  late FakeCatalogApiClient api;
  late ProductTypeLinksRemoteDataSourceImpl dataSource;

  setUp(() {
    api = FakeCatalogApiClient();
    dataSource = ProductTypeLinksRemoteDataSourceImpl(api);
  });

  test('bulk attribute unlink is scoped to the product type and link ids', () async {
    await dataSource.deleteAttributeLinks(9, [41, 42]);

    expect(api.lastRequest.method, 'DELETE');
    expect(api.lastRequest.path, ProductTypeLinksEndpoints.attributeLinks.toStringPath());
    expect(api.lastRequest.query, {
      'product_type_id': 'eq.9',
      'attribute_id': 'in.(41,42)',
    });
    expect(api.lastRequest.options?.headers?['Prefer'], 'return=minimal');
  });

  test('bulk option-set unlink is scoped to the product type and link ids', () async {
    await dataSource.deleteOptionSetLinks(9, [51, 52]);

    expect(api.lastRequest.method, 'DELETE');
    expect(api.lastRequest.path, ProductTypeLinksEndpoints.optionSetLinks.toStringPath());
    expect(api.lastRequest.query, {
      'product_type_id': 'eq.9',
      'option_set_id': 'in.(51,52)',
    });
  });

  test('bulk size-group unlink only targets selected link row ids', () async {
    await dataSource.deleteSizeGroupLinks([61, 62]);

    expect(api.lastRequest.method, 'DELETE');
    expect(api.lastRequest.path, ProductTypeLinksEndpoints.sizeGroupLinks.toStringPath());
    expect(api.lastRequest.query, {'id': 'in.(61,62)'});
  });

  test('empty bulk unlink sends no database request', () async {
    await dataSource.deleteAttributeLinks(9, []);

    expect(api.requests, isEmpty);
  });
}
