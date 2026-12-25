import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoices_list_cubit.dart';

class _Repository extends Fake implements PurchaseInvoicesRepository {
  final queries = <PurchaseInvoiceListQuery>[];

  @override
  Future<Either<Failure, PaginatedResult<PurchaseInvoice>>> getInvoices(
    PurchaseInvoiceListQuery query,
  ) async {
    queries.add(query);
    return Right(
      PaginatedResult(
        items: const [],
        totalCount: 0,
        currentPage: query.page,
        totalPages: 0,
      ),
    );
  }
}

AccessSnapshot _access() => const AccessSnapshot(
  userId: 'user',
  username: 'buyer',
  email: null,
  isSuperAdmin: false,
  roles: [],
  permissions: {Permission('purchasing.view')},
  branches: [
    AccessBranch(
      id: 1, code: 'B', name: 'Branch', canView: true, canOperate: false,
    ),
  ],
  warehouses: [],
  posTerminals: [],
);

void main() {
  test('missing access fails closed without a list request', () async {
    final repository = _Repository();
    final cubit = PurchaseInvoicesListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
      readAccess: () => null,
    );
    addTearDown(cubit.close);
    await cubit.load();
    expect(repository.queries, isEmpty);
    expect(cubit.state.failure, isA<PermissionFailure>());
  });

  test('page size is resolved by shared options and resets current page', () async {
    final repository = _Repository();
    final cubit = PurchaseInvoicesListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
      readAccess: _access,
    );
    addTearDown(cubit.close);
    await cubit.setPage(2);
    await cubit.setPageSize(50);
    expect(repository.queries.last.page, 1);
    expect(repository.queries.last.pageSize, 50);
    await cubit.setPageSize(17);
    expect(repository.queries.last.pageSize, 25);
  });

  test('branch filter cannot fetch a branch outside the access snapshot', () async {
    final repository = _Repository();
    final cubit = PurchaseInvoicesListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
      readAccess: _access,
    );
    addTearDown(cubit.close);
    await cubit.setBranch(999);
    expect(repository.queries, isEmpty);
    expect(cubit.state.failure, isA<PermissionFailure>());
  });

  test('supplier filter keeps its label and clears with the query', () async {
    final repository = _Repository();
    final cubit = PurchaseInvoicesListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
      readAccess: _access,
    );
    addTearDown(cubit.close);
    await cubit.setPage(2);
    await cubit.setSupplier(42, name: 'Acme Supplies');

    expect(cubit.state.query.supplierId, 42);
    expect(cubit.state.query.supplierName, 'Acme Supplies');
    expect(cubit.state.query.page, 1);
    expect(cubit.state.query.hasActiveFilters, isTrue);
    expect(repository.queries.last.supplierId, 42);

    await cubit.setSupplier(null);
    expect(cubit.state.query.supplierId, isNull);
    expect(cubit.state.query.supplierName, isNull);
    expect(cubit.state.query.hasActiveFilters, isFalse);
  });
}
