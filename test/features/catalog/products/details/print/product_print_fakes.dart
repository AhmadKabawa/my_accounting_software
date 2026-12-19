import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_selection.dart';

final class _AccessRepository implements AccessRepository {
  _AccessRepository(this.snapshot);

  final AccessSnapshot snapshot;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      Right(snapshot);
}

final class FakeProductPrintRepository implements ProductPrintRepository {
  FakeProductPrintRepository(this.data);

  final ProductPrintData data;
  ProductPrintSelection? selection;
  int calls = 0;
  List<int> requested = const [];

  @override
  Future<Either<Failure, ProductPrintData>> load({
    required List<int> variantIds,
    required ProductPrintSelection selection,
  }) async {
    calls++;
    requested = variantIds;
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

ProductPrintData printFixture() => ProductPrintData(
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

Future<AccessCubit> printAccess(Iterable<Permission> permissions) async {
  final cubit = AccessCubit(
    getMyAccess: GetMyAccessUseCase(
      _AccessRepository(_accessSnapshot(permissions)),
    ),
  );
  await cubit.load();
  return cubit;
}
