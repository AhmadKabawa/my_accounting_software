import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';

typedef SalesPage = ({
  PaginatedResult<SalesHistoryRow> page,
  int secondaryCount,
});

abstract interface class SalesRepository {
  Future<Either<Failure, SalesPage>> search(SalesQuery query);
  Future<Either<Failure, PaginatedResult<SalesFilterOption>>> options(
    SalesFilter filter, {
    required bool returns,
    required int page,
    required String search,
  });
  Future<Either<Failure, SalesHistoryDocument>> document(
    int id, {
    required bool returns,
  });
  Future<Either<Failure, SalesReturnContext>> returnContext(int saleId);
  Future<Either<Failure, PostedSalesReturn>> submit(SalesReturnRequest request);
  Future<Either<Failure, PaginatedResult<ReturnCustomer>>> returnCustomers({
    required String search,
    required int page,
  });
  Future<Either<Failure, ReturnCustomer>> quickAddReturnCustomer({
    required String name,
    required String phone,
    required bool canRead,
  });
}
