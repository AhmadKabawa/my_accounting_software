import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_selection.dart';
import 'package:flutter_test/flutter_test.dart';

final class _AccessRepository implements AccessRepository {
  _AccessRepository(this.snapshot);

  final AccessSnapshot snapshot;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      Right(snapshot);
}

final class _PrintRepository implements ProductPrintRepository {
  _PrintRepository(this.data);

  final ProductPrintData data;
  ProductPrintSelection? selection;

  @override
  Future<Either<Failure, ProductPrintData>> load({
    required List<int> variantIds,
    required ProductPrintSelection selection,
  }) async {
    this.selection = selection;
    return Right(data);
  }
}

AccessSnapshot _accessSnapshot(Iterable<Permission> permissions) =>
    AccessSnapshot(
      userId: 'user',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: permissions.toSet(),
      branches: const [],
      warehouses: const [],
      posTerminals: const [],
    );

ProductPrintData _data() => ProductPrintData(
  generatedAt: null,
  priceAt: null,
  currencies: const [],
  priceLists: const [],
  missingVariantIds: const [99],
  items: const [
    ProductPrintItem({
      'variant_id': 1,
      'is_active': true,
      'sku': 'SKU-1',
      'product': {'name': 'Active'},
    }),
    ProductPrintItem({
      'variant_id': 2,
      'is_active': false,
      'sku': 'SKU-2',
      'product': {'name': 'Inactive'},
    }),
  ],
);

Future<AccessCubit> _access(Iterable<Permission> permissions) async {
  final cubit = AccessCubit(
    getMyAccess: GetMyAccessUseCase(
      _AccessRepository(_accessSnapshot(permissions)),
    ),
  );
  await cubit.load();
  return cubit;
}

void main() {
  test('prices are not requested without catalog or pricing permission',
      () async {
    final access = await _access(const []);
    final repository = _PrintRepository(_data());
    final loader = ProductPrintLoader(
      repository: repository,
      access: access,
    );

    final result = await loader.load(
      [1, 2],
      ProductPrintSelection(priceListIds: [10], currencyIds: [20]),
    );

    expect(repository.selection?.priceListIds, isEmpty);
    expect(repository.selection?.currencyIds, isEmpty);
    result.fold(
      (_) => fail('unexpected failure'),
      (loaded) {
        expect(loaded.records, hasLength(1));
        expect(loaded.records.single.variantId, 1);
        expect(loaded.inactiveVariantIds, [2]);
        expect(loaded.missingVariantIds, [99]);
        expect(loaded.priceStatusByVariant[1], 'unavailable');
        expect(loaded.priceStatusByVariant[2], 'inactive');
        expect(loaded.priceStatusByVariant[99], 'missing');
      },
    );
    await access.close();
  });

  test('catalog permission allows the selected price data request', () async {
    final access = await _access([const Permission('catalog.manage')]);
    final repository = _PrintRepository(_data());
    final loader = ProductPrintLoader(
      repository: repository,
      access: access,
    );

    await loader.load(
      [1],
      ProductPrintSelection(priceListIds: [10], currencyIds: [20]),
    );

    expect(repository.selection?.priceListIds, [10]);
    expect(repository.selection?.currencyIds, [20]);
    await access.close();
  });
}
