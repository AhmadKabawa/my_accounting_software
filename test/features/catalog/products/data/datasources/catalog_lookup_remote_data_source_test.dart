import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  for (final kind in CatalogLookupKind.values) {
    test('unified lookup covers ${kind.name}', () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {'id': 12, 'name': 'Swimwear'},
        ];
      final result = await CatalogLookupRemoteDataSourceImpl(
        api,
      ).getLookup(kind);

      expect(result, isA<ApiSuccess<List<CatalogLookup>>>());
      if (result case ApiSuccess<List<CatalogLookup>>(:final data)) {
        expect(data, const [CatalogLookup(id: 12, name: 'Swimwear')]);
      } else {
        fail('Expected a successful lookup result');
      }
      expect(api.lastRequest.path, '/rest/v1/${kind.table}');
      final expectedSelect = switch (kind) {
        CatalogLookupKind.brands => 'id,name,slug',
        CatalogLookupKind.categories => 'id,name,slug,parent_id,sort_order',
        CatalogLookupKind.colors => 'id,name,code,sort_order',
        CatalogLookupKind.units => 'id,name,symbol,unit_type',
        CatalogLookupKind.ageGroups => 'id,name,min_age,max_age,sort_order',
        CatalogLookupKind.seasons => 'id,name,code,season_type',
        CatalogLookupKind.collections => 'id,name,code',
        CatalogLookupKind.sports => 'id,name,code,sort_order',
        CatalogLookupKind.tags => 'id,name,code',
        CatalogLookupKind.materials => 'id,name,code,material_type',
        CatalogLookupKind.fabricTypes => 'id,name,code,fabric_category',
        CatalogLookupKind.careInstructions =>
          'id,name,code,care_type,sort_order',
        CatalogLookupKind.countries => 'id,name,code',
        CatalogLookupKind.genders => 'id,name,code,sort_order',
        CatalogLookupKind.productTypes => 'id,name,code,sort_order',
      };
      expect(api.lastRequest.query['select'], expectedSelect);
      expect(api.lastRequest.query['is_active'], 'eq.true');
      final expectedCode =
          kind == CatalogLookupKind.brands ||
              kind == CatalogLookupKind.categories
          ? 'slug'
          : kind == CatalogLookupKind.units
          ? 'symbol'
          : 'code';
      expect(expectedCode, isNotEmpty);
      final expectedOrder = switch (kind) {
        CatalogLookupKind.categories ||
        CatalogLookupKind.colors ||
        CatalogLookupKind.ageGroups ||
        CatalogLookupKind.sports ||
        CatalogLookupKind.careInstructions ||
        CatalogLookupKind.genders ||
        CatalogLookupKind.productTypes =>
          'sort_order.asc.nullslast,name.asc,id.asc',
        _ => 'name.asc,id.asc',
      };
      expect(api.lastRequest.query['order'], expectedOrder);
    });
  }

  test('lookup by ID requests only the persisted row', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 29, 'name': 'New brand', 'slug': 'new-brand'},
      ];
    final result = await CatalogLookupRemoteDataSourceImpl(
      api,
    ).getLookupById(CatalogLookupKind.brands, 29);

    expect(result, isA<ApiSuccess<List<CatalogLookup>>>());
    if (result case ApiSuccess<List<CatalogLookup>>(:final data)) {
      expect(data, const [
        CatalogLookup(id: 29, name: 'New brand', code: 'new-brand'),
      ]);
    } else {
      fail('Expected a successful lookup result');
    }
    expect(api.lastRequest.path, '/rest/v1/brands');
    expect(api.lastRequest.query['id'], 'eq.29');
    expect(api.lastRequest.query['limit'], '1');
    expect(api.lastRequest.query['select'], 'id,name,slug');
    expect(api.lastRequest.query['is_active'], 'eq.true');
  });

  for (final kind in CatalogLookupKind.values) {
    test('search projection maps the real columns for ${kind.name}', () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {
            'id': 12,
            'name': 'Example',
            'code': 'EX',
            'slug': 'example',
            'symbol': 'ea',
            'parent_id': 3,
          },
        ];
      final result = await CatalogLookupRemoteDataSourceImpl(
        api,
      ).getLookup(kind, activeOnly: true);

      expect(result, isA<ApiSuccess<List<CatalogLookup>>>());
      expect(api.lastRequest.path, '/rest/v1/${kind.table}');
      expect(api.lastRequest.query['select'], contains('id,name'));
      expect(api.lastRequest.query['is_active'], 'eq.true');
    });
  }

  test('brands use server pagination and escaped name/slug search', () async {
    final api = FakeCatalogApiClient()
      ..totalCount = 40
      ..rows = [
        {'id': 12, 'name': 'North', 'slug': 'north'},
      ];
    final result = await CatalogLookupRemoteDataSourceImpl(
      api,
    ).searchLookup(CatalogLookupKind.brands, const LookupQuery(search: 'a_b%'));

    expect(result, isA<ApiSuccess<dynamic>>());
    expect(api.lastRequest.method, 'GET_PAGE');
    expect(api.lastRequest.page, 1);
    expect(api.lastRequest.limit, 25);
    expect(api.lastRequest.query['order'], 'name.asc,id.asc');
    expect(api.lastRequest.query['or'], contains(r'\_'));
    expect(api.lastRequest.query['or'], contains(r'\%'));
  });

  test('server lookup translates sort, code, and category level', () async {
    final api = FakeCatalogApiClient()..totalCount = 1;
    await CatalogLookupRemoteDataSourceImpl(api).searchLookup(
      CatalogLookupKind.categories,
      const LookupQuery(
        sort: LookupSort(field: LookupSortField.code, ascending: false),
        hasCode: true,
        level: LookupLevel.rootsOnly,
      ),
    );

    expect(api.lastRequest.query['order'], 'slug.desc,id.asc');
    expect(api.lastRequest.query['and'], contains('slug.not.is.null'));
    expect(api.lastRequest.query['parent_id'], 'is.null');
  });

  test(
    'categories apply parent filter only when a parent is selected',
    () async {
      final api = FakeCatalogApiClient()..totalCount = 1;
      await CatalogLookupRemoteDataSourceImpl(api).searchLookup(
        CatalogLookupKind.categories,
        const LookupQuery(parentId: 7, page: 2),
      );

      expect(api.lastRequest.query['parent_id'], 'eq.7');
      expect(api.lastRequest.page, 2);
      expect(
        api.lastRequest.query['order'],
        'sort_order.asc.nullslast,name.asc,id.asc',
      );
    },
  );

  test('local product type lookups use sort_order before name', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 12, 'name': 'Swimwear', 'code': 'SW', 'sort_order': 3},
      ];
    await CatalogLookupRemoteDataSourceImpl(
      api,
    ).getLookup(CatalogLookupKind.productTypes, activeOnly: true);
    expect(api.lastRequest.query['select'], contains('sort_order'));
    expect(
      api.lastRequest.query['order'],
      'sort_order.asc.nullslast,name.asc,id.asc',
    );
  });

  test(
    'rejects malformed legacy lookup rows instead of inventing labels',
    () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {'id': 'not-an-id', 'name': null},
        ];
      await expectLater(
        CatalogLookupRemoteDataSourceImpl(
          api,
        ).getLookup(CatalogLookupKind.brands),
        throwsA(isA<FormatException>()),
      );
    },
  );
}
