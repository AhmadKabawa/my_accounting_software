import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';

void main() {
  test('loads results and retains selected IDs across refresh', () async {
    final repository = _LookupRepository()
      ..allItems = const [CatalogLookup(id: 1, name: 'Shoes', code: 'SH')];
    final cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.productTypes,
      selectedIds: {9},
    );

    await cubit.load();
    expect(cubit.state.status, LookupPickerStatus.content);
    expect(cubit.state.items, const [
      CatalogLookup(id: 1, name: 'Shoes', code: 'SH'),
    ]);
    expect(cubit.state.selectedIds, {9});

    cubit.setSelected({1, 9});
    await cubit.refresh();
    expect(cubit.state.selectedIds, {1, 9});
    await cubit.close();
  });

  test('debounces query changes and only fetches the latest value', () async {
    final repository = _LookupRepository()
      ..allItems = const [CatalogLookup(id: 1, name: 'Shoes', code: 'SH')];
    final cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.productTypes,
    );

    cubit.search('s');
    cubit.search('sh');
    expect(repository.searchCalls, 0);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    expect(repository.searchCalls, 0);
    expect(cubit.state.items, const [
      CatalogLookup(id: 1, name: 'Shoes', code: 'SH'),
    ]);
    await cubit.close();
  });

  test('appends pages without losing the selection', () async {
    final repository = _LookupRepository()..totalCount = 26;
    final cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.categories,
    );

    await cubit.load();
    cubit.setSelected({1});
    expect(cubit.state.hasMore, isTrue);
    await cubit.loadMore();
    expect(cubit.state.items.map((item) => item.id), [1, 2]);
    expect(cubit.state.selectedIds, {1});
    expect(cubit.state.hasMore, isFalse);
    await cubit.close();
  });

  test(
    'applies active-only and parent filters without dropping selections',
    () async {
      final repository = _LookupRepository();
      final cubit = LookupPickerCubit(
        searchLookup: SearchCatalogLookupUseCase(repository),
        getLookup: GetCatalogLookupUseCase(repository),
        kind: CatalogLookupKind.categories,
        selectedIds: {7},
      );

      await cubit.setActiveOnly(false);
      await cubit.setParentId(4);
      expect(repository.queries.last.activeOnly, isFalse);
      expect(repository.queries.last.parentId, 4);
      expect(cubit.state.selectedIds, {7});
      await cubit.setParentId(null);
      expect(repository.queries.last.parentId, isNull);
      expect(cubit.state.selectedIds, {7});
      await cubit.close();
    },
  );

  test('loads a newly created item outside the current server page', () async {
    final repository = _LookupRepository()
      ..totalCount = 30
      ..allItems = const [
        CatalogLookup(id: 1, name: 'First page item'),
        CatalogLookup(id: 29, name: 'Newly created item'),
      ];
    final cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.categories,
    );

    await cubit.load();
    expect(cubit.state.items.map((item) => item.id), [1]);

    final created = await cubit.loadById(29);

    expect(created, const CatalogLookup(id: 29, name: 'Newly created item'));
    expect(cubit.state.items.map((item) => item.id), [1, 29]);
    expect(cubit.state.selectedIds, {29});
    await cubit.close();
  });

  test('keeps an ID-hydrated local item in cache after refresh', () async {
    final repository = _LookupRepository()
      ..allItems = const [CatalogLookup(id: 1, name: 'Existing')];
    final cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.productTypes,
    );

    await cubit.load();
    repository.allItems = const [
      CatalogLookup(id: 1, name: 'Existing'),
      CatalogLookup(id: 2, name: 'Newly created'),
    ];

    expect(
      await cubit.loadById(2),
      const CatalogLookup(id: 2, name: 'Newly created'),
    );
    await cubit.refresh();

    expect(cubit.state.items.map((item) => item.id), [1, 2]);
    expect(cubit.state.selectedIds, {2});
    await cubit.close();
  });

  test(
    'applyQuery resets the page and loadMore retains filters and sort',
    () async {
      final repository = _LookupRepository()..totalCount = 26;
      final cubit = LookupPickerCubit(
        searchLookup: SearchCatalogLookupUseCase(repository),
        getLookup: GetCatalogLookupUseCase(repository),
        kind: CatalogLookupKind.categories,
      );

      await cubit.applyQuery(
        search: 'shoe',
        hasCode: true,
        level: LookupLevel.rootsOnly,
        sort: const LookupSort(field: LookupSortField.code, ascending: false),
      );
      expect(repository.queries.last.page, 1);
      expect(repository.queries.last.search, 'shoe');
      expect(repository.queries.last.hasCode, true);
      expect(repository.queries.last.level, LookupLevel.rootsOnly);
      expect(
        repository.queries.last.sort,
        const LookupSort(field: LookupSortField.code, ascending: false),
      );

      await cubit.loadMore();
      expect(repository.queries.last.page, 2);
      expect(repository.queries.last.hasCode, true);
      expect(repository.queries.last.sort?.field, LookupSortField.code);
      await cubit.close();
    },
  );

  test('exposes an error and retry recovers', () async {
    final repository = _LookupRepository()..failNext = true;
    final cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.brands,
    );

    await cubit.load();
    expect(cubit.state.status, LookupPickerStatus.error);
    await cubit.retry();
    expect(cubit.state.status, LookupPickerStatus.content);
    await cubit.close();
  });
}

class _LookupRepository implements CatalogLookupRepository {
  int searchCalls = 0;
  int totalCount = 1;
  List<CatalogLookup> allItems = const [];
  bool failNext = false;
  final queries = <LookupQuery>[];

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => Right(allItems);

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async {
    for (final item in allItems) {
      if (item.id == id) return Right(item);
    }
    return const Right(null);
  }

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async {
    searchCalls++;
    queries.add(query);
    if (failNext) {
      failNext = false;
      return const Left(PermissionFailure());
    }
    final item = CatalogLookup(
      id: query.page,
      name: query.page == 1 ? 'Shoes' : 'Shirts',
      code: query.page == 1 ? 'SH' : 'TS',
    );
    return Right(
      LookupPage(
        items: [item],
        totalCount: totalCount,
        page: query.page,
        pageSize: query.pageSize,
      ),
    );
  }
}
