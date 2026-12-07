import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_cubit.dart';

class _CatalogLookupRepository implements CatalogLookupRepository {
  final searches = <LookupQuery>[];

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => Right([const CatalogLookup(id: 1, name: 'Clothing')]);

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async => const Right(null);

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async {
    searches.add(query);
    final label = query.search.isEmpty ? 'Acme' : 'Acme ${query.search}';
    return Right(
      LookupPage(
        items: [CatalogLookup(id: 9, name: label)],
        totalCount: 1,
        page: 1,
        pageSize: query.pageSize,
      ),
    );
  }
}

void main() {
  test(
    'loads product types and searches brands through the paged lookup',
    () async {
      final repository = _CatalogLookupRepository();
      final cubit = ProductFilterLookupsCubit(
        getLookup: GetCatalogLookupUseCase(repository),
        searchLookup: SearchCatalogLookupUseCase(repository),
      );

      await cubit.load();
      expect(cubit.state.productTypes.single.name, 'Clothing');
      expect(cubit.state.brands.single.name, 'Acme');
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.brandsLoading, isFalse);

      await cubit.searchBrands('north');
      expect(repository.searches.map((query) => query.search), ['', 'north']);
      expect(cubit.state.brands.single.name, 'Acme north');
      expect(cubit.state.brandsLoading, isFalse);

      await cubit.close();
    },
  );
}
