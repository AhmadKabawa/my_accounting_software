import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';

import 'pos_portal_models.dart';

abstract interface class PosPortalRepository {
  Future<Either<Failure, PosPortalInbox>> inbox(
    int branchId,
    int sessionId,
    PosPortalInboxQuery query,
  );
  Future<Either<Failure, PosPortalClaim>> claim({
    required int sessionId,
    required String uuid,
    required String saleUuid,
    required int priceListId,
  });
  Future<Either<Failure, Unit>> release(int sessionId, String uuid);
  Future<Either<Failure, Unit>> returnCart(
    int sessionId,
    String uuid,
    String reason,
  );
}
