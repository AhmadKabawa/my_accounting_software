import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/cubit/lookup_picker_state.dart';

void main() {
  test('loads results and retains selected IDs across refresh', () async {
    final repository = _LookupRepository();
    final cubit = LookupPickerCubit(
      searchLookup: SearchCatalogLookupUseCase(repository),
      kind: CatalogLookupKind.productTypes,
      selectedIds: {9},
    );

    await cubit.load();
    expect(cubit.state.status, LookupPickerStatus.content);
    expect(cubit.state.items, const [CatalogLookup(id: 1, name: 'Shoes', code: 'SH')]);
    expect(cubit.state.selectedIds, {9});

    cubit.setSelected({1, 9});
    await cubit.refresh();
    expect(cubit.state.selectedIds, {1, 9});
    await cubit.close();
  });
}

class _LookupRepository implements CatalogLookupRepository {
  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(CatalogLookupKind kind) async =>
      const Right([]);

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async => Right(
    LookupPage(
      items: const [CatalogLookup(id: 1, name: 'Shoes', code: 'SH')],
      totalCount: 1,
      page: query.page,
      pageSize: query.pageSize,
    ),
  );
}
