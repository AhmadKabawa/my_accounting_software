import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_supplier_lookup_cubit.dart';

class _SupplierRepository extends Fake
    implements PurchaseInvoiceReferenceRepository {
  final requests = <(String, int, bool)>[];
  bool failSecondPageOnce = false;

  @override
  Future<Either<Failure, PaginatedResult<PurchaseSupplierOption>>> suppliers({
    required String search,
    required int page,
    Set<int> currencyIds = const {},
    bool includeInactive = false,
  }) async {
    requests.add((search, page, includeInactive));
    if (page == 2 && failSecondPageOnce) {
      failSecondPageOnce = false;
      return const Left(PermissionFailure());
    }
    return Right(
      PaginatedResult(
        items: [
          PurchaseSupplierOption(
            id: page,
            partyId: page + 10,
            name: 'Supplier $page',
            defaultCurrencyId: null,
            paymentTermsDays: null,
          ),
        ],
        totalCount: 2,
        currentPage: page,
        totalPages: 2,
      ),
    );
  }
}

void main() {
  test('supplier lookup fails closed before requesting data', () async {
    final repository = _SupplierRepository();
    final cubit = PurchaseSupplierLookupCubit(
      repository: repository,
      canRead: () => false,
    );
    addTearDown(cubit.close);

    await cubit.load();

    expect(repository.requests, isEmpty);
    expect(cubit.state.failure, isA<PermissionFailure>());
    expect(cubit.canRead, isFalse);
  });

  test('supplier lookup pages through the feature reference repository', () async {
    final repository = _SupplierRepository()..failSecondPageOnce = true;
    final cubit = PurchaseSupplierLookupCubit(
      repository: repository,
      canRead: () => true,
    );
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.load(append: true);
    expect(cubit.state.page, 1);
    expect(cubit.state.hasMore, isTrue);
    expect(cubit.state.failure, isA<PermissionFailure>());

    await cubit.load(append: true);

    expect(repository.requests, [
      ('', 1, true),
      ('', 2, true),
      ('', 2, true),
    ]);
    expect(cubit.state.items.map((item) => item.id), [1, 2]);
    expect(cubit.state.hasMore, isFalse);
  });
}
