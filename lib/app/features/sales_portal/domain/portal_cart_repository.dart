import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import 'portal_cart_models.dart';

abstract interface class PortalCartRepository {
  Future<Either<Failure, PortalCustomerPage>> searchCustomers(
    int branchId,
    String query, {
    int offset = 0,
  });
  Future<Either<Failure, PortalQuickCustomer>> quickAddCustomer({
    required String name,
    required String phone,
  });
  Future<Either<Failure, PortalCart>> saveCart(
    int branchId,
    PortalCartDraft draft,
  );
  Future<Either<Failure, PortalSendResult>> sendCart(String uuid);
  Future<Either<Failure, PortalCart>> cancelCart(String uuid, {String? reason});
  Future<Either<Failure, PaginatedResult<PortalCartSummary>>> myCarts(
    int branchId,
    PortalCartsQuery query,
  );

  /// Ignores the day filter, so it recovers a cart after a lost response.
  Future<Either<Failure, PortalCart>> cart(int branchId, String uuid);
}
