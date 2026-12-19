import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/catalog_lookup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import '../../../support/fake_catalog_api_client.dart';

LookupPickerCubit _createCubit(
  FakeCatalogApiClient api,
  CatalogLookupKind kind, {
  Set<int> selectedIds = const {},
  int? parentId,
}) {
  final repository = CatalogLookupRepositoryImpl(
    CatalogLookupRemoteDataSourceImpl(api),
  );
  return LookupPickerCubit(
    searchLookup: SearchCatalogLookupUseCase(repository),
    getLookup: GetCatalogLookupUseCase(repository),
    kind: kind,
    selectedIds: selectedIds,
    parentId: parentId,
  );
}

void main() {
  test(
    'local genders load their code and sort_order from the real datasource',
    () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {'id': 2, 'name': 'Women', 'code': 'W', 'sort_order': 2},
          {'id': 1, 'name': 'Men', 'code': 'M', 'sort_order': 1},
        ];
      final cubit = _createCubit(api, CatalogLookupKind.genders);
      await cubit.load();

      expect(cubit.state.items, const [
        CatalogLookup(id: 2, name: 'Women', code: 'W', sortOrder: 2),
        CatalogLookup(id: 1, name: 'Men', code: 'M', sortOrder: 1),
      ]);
      expect(api.lastRequest.query['select'], 'id,name,code,sort_order');
      expect(
        api.lastRequest.query['order'],
        'sort_order.asc.nullslast,name.asc,id.asc',
      );
      await cubit.close();
    },
  );

  test(
    'local catalogs ignore search text and return every loaded row',
    () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {'id': 1, 'name': 'Men', 'code': 'M', 'sort_order': 1},
          {'id': 2, 'name': 'Women', 'code': 'W', 'sort_order': 2},
        ];
      final cubit = _createCubit(api, CatalogLookupKind.genders);

      await cubit.searchImmediately('there-is-no-match');

      expect(cubit.state.items.map((item) => item.name), ['Men', 'Women']);
      expect(api.requests, hasLength(1));
      expect(api.lastRequest.method, 'GET');
      await cubit.close();
    },
  );

  test('empty size group returns an empty lookup state', () async {
    final api = FakeCatalogApiClient()..rows = [];
    final cubit = _createCubit(api, CatalogLookupKind.sizes, parentId: 7);

    await cubit.load();

    expect(cubit.state.status, LookupPickerStatus.empty);
    expect(cubit.state.items, isEmpty);
    await cubit.close();
  });

  test('sizes lookup is scoped to the selected size group', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {
          'id': 1,
          'name': 'Small',
          'code': 'S',
          'size_group_id': 7,
          'sort_order': 1,
        },
        {
          'id': 2,
          'name': 'Large',
          'code': 'L',
          'size_group_id': 8,
          'sort_order': 2,
        },
      ];
    final cubit = _createCubit(api, CatalogLookupKind.sizes, parentId: 7);

    await cubit.load();
    expect(cubit.state.items.map((item) => item.id), [1]);
    expect(cubit.state.items.single.parentId, 7);

    await cubit.setParentId(8);
    expect(cubit.state.items.map((item) => item.id), [2]);
    await cubit.close();
  });

  test(
    'failed loadMore retries the same append page without duplicating page one',
    () async {
      final api = FakeCatalogApiClient()
        ..totalCount = 50
        ..rows = [
          {'id': 1, 'name': 'First', 'slug': 'first'},
        ];
      final cubit = _createCubit(api, CatalogLookupKind.brands);
      await cubit.load();
      expect(cubit.state.items.map((item) => item.id), [1]);

      api.rows = [
        {'id': 2, 'name': 'Second', 'slug': 'second'},
      ];
      api.nextPaginatedFailure = CacheException();
      await cubit.loadMore();
      expect(cubit.state.status, LookupPickerStatus.error);
      expect(api.lastRequest.page, 2);

      await cubit.retry();

      expect(api.lastRequest.page, 2);
      expect(cubit.state.items.map((item) => item.id), [1, 2]);
      await cubit.close();
    },
  );

  test('failed initial load retries page one', () async {
    final api = FakeCatalogApiClient()
      ..totalCount = 30
      ..rows = [
        {'id': 1, 'name': 'First', 'slug': 'first'},
      ];
    final cubit = _createCubit(api, CatalogLookupKind.brands);
    api.nextPaginatedFailure = CacheException();

    await cubit.load();
    expect(cubit.state.status, LookupPickerStatus.error);
    await cubit.retry();

    expect(api.lastRequest.page, 1);
    expect(cubit.state.items.single.id, 1);
    await cubit.close();
  });

  test(
    'known retains selected names across server searches and resolve returns them',
    () async {
      final api = FakeCatalogApiClient()
        ..totalCount = 30
        ..rows = [
          {'id': 1, 'name': 'First', 'slug': 'first'},
        ];
      final cubit = _createCubit(
        api,
        CatalogLookupKind.brands,
        selectedIds: {1},
      );
      await cubit.load();

      api.rows = [
        {'id': 2, 'name': 'Second', 'slug': 'second'},
      ];
      await cubit.searchImmediately('second');

      expect(cubit.state.items.map((item) => item.id), [2]);
      expect(
        cubit.resolve(1),
        const CatalogLookup(id: 1, name: 'First', code: 'first'),
      );
      await cubit.close();
    },
  );

  test('setActiveOnly false omits is_active for local catalogs', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 1, 'name': 'Women', 'code': 'W', 'sort_order': 1},
      ];
    final cubit = _createCubit(api, CatalogLookupKind.genders);

    await cubit.setActiveOnly(false);

    expect(api.lastRequest.query.containsKey('is_active'), isFalse);
    await cubit.close();
  });

  test(
    'refresh refetches local catalogs and preserves created items',
    () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {'id': 1, 'name': 'Existing', 'code': 'EX', 'sort_order': 1},
        ];
      final cubit = _createCubit(api, CatalogLookupKind.genders);
      await cubit.load();
      cubit.insertCreated(const CatalogLookup(id: 99, name: 'Created'));

      final requestCount = api.requests.length;
      api.rows = [
        {'id': 2, 'name': 'Refreshed', 'code': 'RF', 'sort_order': 2},
      ];
      await cubit.refresh();

      expect(api.requests, hasLength(requestCount + 1));
      expect(cubit.state.items.map((item) => item.id), containsAll([2, 99]));
      expect(cubit.resolve(99), const CatalogLookup(id: 99, name: 'Created'));
      await cubit.close();
    },
  );
}
