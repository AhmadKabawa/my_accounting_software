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
        CatalogLookupKind.products => 'id,name,model_code,status',
        CatalogLookupKind.brands => 'id,name,slug',
        CatalogLookupKind.categories => 'id,name,slug,parent_id,sort_order',
        CatalogLookupKind.sizeGroups => 'id,name,code,is_active',
        CatalogLookupKind.sizes =>
          'id,name,code,size_group_id,sort_order,is_active',
        CatalogLookupKind.colors => 'id,name,code,sort_order',
        CatalogLookupKind.units => 'id,name,symbol,unit_type',
        CatalogLookupKind.ageGroups => 'id,name,min_age,max_age,sort_order',
        CatalogLookupKind.seasons => 'id,name,code,season_type',
        CatalogLookupKind.collections => 'id,name,code',
        CatalogLookupKind.sports => 'id,name,code,sort_order',
        CatalogLookupKind.tags => 'id,name,slug',
        CatalogLookupKind.materials => 'id,name,code,material_type',
        CatalogLookupKind.fabricTypes => 'id,name,code,fabric_category',
        CatalogLookupKind.careInstructions =>
          'id,name,code,care_type,sort_order',
        CatalogLookupKind.countries => 'id,name,code',
        CatalogLookupKind.genders => 'id,name,code,sort_order',
        CatalogLookupKind.productTypes => 'id,name,code,sort_order',
      };
      expect(api.lastRequest.query['select'], expectedSelect);
      if (kind == CatalogLookupKind.products) {
        expect(api.lastRequest.query['status'], 'neq.archived');
        expect(api.lastRequest.query.containsKey('is_active'), isFalse);
      } else {
        expect(api.lastRequest.query['is_active'], 'eq.true');
      }
      final expectedOrder = switch (kind) {
        CatalogLookupKind.categories ||
        CatalogLookupKind.colors ||
        CatalogLookupKind.ageGroups ||
        CatalogLookupKind.sports ||
        CatalogLookupKind.careInstructions ||
        CatalogLookupKind.sizes ||
        CatalogLookupKind.genders ||
        CatalogLookupKind.productTypes =>
          'sort_order.asc.nullslast,name.asc,id.asc',
        _ => 'name.asc,id.asc',
      };
      expect(api.lastRequest.query['order'], expectedOrder);
    });
  }

  test(
    'products use server paging and search model code while excluding archived rows',
    () async {
      final api = FakeCatalogApiClient()
        ..totalCount = 1
        ..rows = [
          {
            'id': 41,
            'name': 'Trail shoe',
            'model_code': 'SH-41',
            'status': 'published',
          },
        ];
      final result = await CatalogLookupRemoteDataSourceImpl(api).searchLookup(
        CatalogLookupKind.products,
        const LookupQuery(search: 'SH-41'),
      );

      expect(result, isA<ApiSuccess<dynamic>>());
      expect(api.lastRequest.method, 'GET_PAGE');
      expect(api.lastRequest.path, '/rest/v1/products');
      expect(api.lastRequest.query['select'], 'id,name,model_code,status');
      expect(api.lastRequest.query['status'], 'neq.archived');
      expect(api.lastRequest.query['or'], contains('model_code.ilike'));
    },
  );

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
    test('search projection maps code and metadata for ${kind.name}', () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {
            'id': 12,
            'name': 'Example',
            'code': 'EX',
            'model_code': 'MODEL-12',
            'status': 'published',
            'slug': 'example-slug',
            'symbol': 'ea',
            'parent_id': 7,
            'size_group_id': 7,
            'sort_order': 14,
          },
        ];
      final result = await CatalogLookupRemoteDataSourceImpl(
        api,
      ).getLookup(kind, activeOnly: true);

      expect(result, isA<ApiSuccess<List<CatalogLookup>>>());
      final item = (result as ApiSuccess<List<CatalogLookup>>).data.single;
      final expectedCode = switch (kind) {
        CatalogLookupKind.products => 'MODEL-12',
        CatalogLookupKind.brands ||
        CatalogLookupKind.categories ||
        CatalogLookupKind.tags => 'example-slug',
        CatalogLookupKind.units => 'ea',
        _ => 'EX',
      };
      expect(item.code, expectedCode);
      expect(item.parentId, switch (kind) {
        CatalogLookupKind.categories => 7,
        CatalogLookupKind.sizes => 7,
        _ => isNull,
      });
      expect(item.sortOrder, 14);
      expect(item.isActive, isTrue);
      expect(api.lastRequest.path, '/rest/v1/${kind.table}');
    });
  }

  test('size group lookup maps its active state and reference code', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 8, 'name': 'Apparel', 'code': 'APP', 'is_active': true},
      ];
    final result = await CatalogLookupRemoteDataSourceImpl(
      api,
    ).getLookup(CatalogLookupKind.sizeGroups);

    final item = (result as ApiSuccess<List<CatalogLookup>>).data.single;
    expect(api.lastRequest.path, '/rest/v1/size_groups');
    expect(api.lastRequest.query['select'], 'id,name,code,is_active');
    expect(item.code, 'APP');
    expect(item.isActive, isTrue);
    expect(item.parentId, isNull);
  });

  test('size lookups map size_group_id to the parent lookup field', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {
          'id': 12,
          'name': 'Large',
          'code': 'L',
          'size_group_id': 7,
          'sort_order': 2,
        },
      ];
    final result = await CatalogLookupRemoteDataSourceImpl(
      api,
    ).getLookup(CatalogLookupKind.sizes);

    final item = (result as ApiSuccess<List<CatalogLookup>>).data.single;
    expect(api.lastRequest.path, '/rest/v1/sizes');
    expect(
      api.lastRequest.query['select'],
      'id,name,code,size_group_id,sort_order,is_active',
    );
    expect(item.parentId, 7);
    expect(item.sortOrder, 2);
  });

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

  test('hasCode false filters rows without a code', () async {
    final api = FakeCatalogApiClient()..totalCount = 1;
    await CatalogLookupRemoteDataSourceImpl(
      api,
    ).searchLookup(CatalogLookupKind.brands, const LookupQuery(hasCode: false));

    expect(api.lastRequest.query['and'], '(slug.is.null,slug.eq."")');
  });

  test('parent ID takes precedence over roots-only level filter', () async {
    final api = FakeCatalogApiClient()..totalCount = 1;
    await CatalogLookupRemoteDataSourceImpl(api).searchLookup(
      CatalogLookupKind.categories,
      const LookupQuery(parentId: 7, level: LookupLevel.rootsOnly),
    );

    expect(api.lastRequest.query['parent_id'], 'eq.7');
    expect(api.lastRequest.query.containsKey('parent_id'), isTrue);
    expect(
      api.lastRequest.query.values.where(
        (value) => value == 'is.null' || value == 'not.is.null',
      ),
      isEmpty,
    );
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
