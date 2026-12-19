import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';

class _PagedLookupRepository implements CatalogLookupRepository {
  static const allItems = [
    CatalogLookup(id: 1, name: 'Alpha'),
    CatalogLookup(id: 2, name: 'Zulu'),
  ];

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => const Right(allItems);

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
  ) async => Right(
    LookupPage(
      items: const [CatalogLookup(id: 1, name: 'Alpha')],
      totalCount: allItems.length,
      page: query.page,
      pageSize: 1,
    ),
  );
}

void main() {
  late _PagedLookupRepository repository;
  late LookupPickerCubit cubit;

  setUp(() {
    repository = _PagedLookupRepository();
    cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.brands,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'loadById resolves and selects an item outside the loaded first page',
    () async {
      await cubit.load();
      expect(cubit.state.items.map((item) => item.id), [1]);

      final created = await cubit.loadById(2);

      expect(created, const CatalogLookup(id: 2, name: 'Zulu'));
      expect(cubit.state.items.map((item) => item.id), [1, 2]);
      expect(cubit.state.selectedIds, contains(2));
    },
  );

  test(
    'loadById fails closed when the persisted ID cannot be resolved',
    () async {
      await cubit.load();

      expect(await cubit.loadById(999), isNull);
      expect(cubit.state.selectedIds, isEmpty);
    },
  );
}
