import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';

/// Exact posted invoice lookup in the caller's authorized branch/shift.
abstract interface class SalesInvoiceLookup {
  Future<Either<Failure, int>> find(
    String number, {
    required int branchId,
    int? sessionId,
  });
}
