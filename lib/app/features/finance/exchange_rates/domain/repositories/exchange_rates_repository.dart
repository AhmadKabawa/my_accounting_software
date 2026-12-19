import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';

abstract interface class ExchangeRatesRepository {
  Future<Either<Failure, PaginatedResult<ExchangeRate>>> getRates(
    ExchangeRateListQuery q,
  );
  Future<Either<Failure, List<ExchangeRate>>> getLatestApproved();
  Future<Either<Failure, ExchangeRate>> create(ExchangeRateDraft d);
  Future<Either<Failure, Unit>> setApproved(int id, bool approved);
}
