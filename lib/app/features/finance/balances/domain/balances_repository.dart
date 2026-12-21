import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';

abstract interface class BalancesRepository {
  Future<Either<Failure, PaginatedResult<BalanceRow>>> read(
    BalanceQuery query, BalanceScope scope,
  );
}
