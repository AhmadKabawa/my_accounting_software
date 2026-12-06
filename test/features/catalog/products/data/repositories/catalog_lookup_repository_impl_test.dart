import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/catalog_lookup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test('local lookup searches code and applies sort_order then name', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 3, 'name': 'Shirts', 'code': 'TS', 'sort_order': 2},
        {'id': 2, 'name': 'Shoes', 'code': 'SH', 'sort_order': 1},
        {'id': 1, 'name': 'Trousers', 'code': 'TR', 'sort_order': 2},
      ];
    final repository = CatalogLookupRepositoryImpl(
      CatalogLookupRemoteDataSourceImpl(api),
    );

    final result = await repository.searchLookup(
      CatalogLookupKind.productTypes,
      const LookupQuery(search: 'TS', pageSize: 1),
    );

    result.fold((failure) => fail('Unexpected failure: $failure'), (page) {
      expect(page.items, const [
        CatalogLookup(id: 3, name: 'Shirts', code: 'TS', sortOrder: 2),
      ]);
      expect(page.totalCount, 1);
      expect(page.hasMore, isFalse);
    });
  });

  test('server lookup returns a paged result and stable ordering', () async {
    final api = FakeCatalogApiClient()
      ..totalCount = 30
      ..rows = [
        {'id': 7, 'name': 'North', 'slug': 'north'},
      ];
    final repository = CatalogLookupRepositoryImpl(
      CatalogLookupRemoteDataSourceImpl(api),
    );

    final result = await repository.searchLookup(
      CatalogLookupKind.brands,
      const LookupQuery(search: 'nor', page: 1, pageSize: 10),
    );

    result.fold((failure) => fail('Unexpected failure: $failure'), (page) {
      expect(
        page.items.single,
        const CatalogLookup(id: 7, name: 'North', code: 'north'),
      );
      expect(page.totalCount, 30);
      expect(page.hasMore, isTrue);
    });
    expect(api.lastRequest.query['order'], 'name.asc,id.asc');
    expect(api.lastRequest.page, 1);
    expect(api.lastRequest.limit, 10);
  });

  test('loads a created lookup by its exact ID', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 29, 'name': 'New brand', 'slug': 'new-brand'},
      ];
    final repository = CatalogLookupRepositoryImpl(
      CatalogLookupRemoteDataSourceImpl(api),
    );

    final result = await repository.getLookupById(
      CatalogLookupKind.brands,
      29,
    );

    result.fold((failure) => fail('Unexpected failure: $failure'), (item) {
      expect(
        item,
        const CatalogLookup(id: 29, name: 'New brand', code: 'new-brand'),
      );
    });
    expect(api.lastRequest.query['id'], 'eq.29');
  });

  test('returns null when the requested lookup ID is absent', () async {
    final api = FakeCatalogApiClient()..rows = [];
    final repository = CatalogLookupRepositoryImpl(
      CatalogLookupRemoteDataSourceImpl(api),
    );

    final result = await repository.getLookupById(
      CatalogLookupKind.brands,
      999,
    );

    result.fold((failure) => fail('Unexpected failure: $failure'), (item) {
      expect(item, isNull);
    });
  });

  test('maps lookup transport failures to domain failures', () async {
    final api = FakeCatalogApiClient()..nextGetFailure = CacheException();
    final repository = CatalogLookupRepositoryImpl(
      CatalogLookupRemoteDataSourceImpl(api),
    );

    final result = await repository.searchLookup(
      CatalogLookupKind.colors,
      const LookupQuery(search: 'red'),
    );

    expect(result.isLeft(), isTrue);
  });
}
