import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class _AccessRepository implements AccessRepository {
  _AccessRepository(this.permissions);

  final Set<Permission> permissions;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'test-user',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: permissions,
      branches: const [],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

void main() {
  test(
    'write capability comes only from the server catalog.manage grant',
    () async {
      final access = AccessCubit(
        getMyAccess: GetMyAccessUseCase(
          _AccessRepository({const Permission('catalog.manage')}),
        ),
      );
      await access.load();

      final scope = ProductDetailsScope.fromAccess(
        productId: 7,
        accessCubit: access,
        registry: ProductDraftRegistry(),
      );

      expect(scope.canManage, isTrue);
      expect(scope.readOnly, isFalse);
      await access.close();
    },
  );

  test(
    'authenticated snapshot without catalog.manage remains read-only',
    () async {
      final access = AccessCubit(
        getMyAccess: GetMyAccessUseCase(_AccessRepository({})),
      );
      await access.load();

      final scope = ProductDetailsScope.fromAccess(
        productId: 7,
        accessCubit: access,
        registry: ProductDraftRegistry(),
      );

      expect(scope.canManage, isFalse);
      expect(scope.readOnly, isTrue);
      await access.close();
    },
  );
}
