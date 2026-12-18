import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';

class GetExchangeRatesUseCase
    extends UseCase<PaginatedResult<ExchangeRate>, ExchangeRateListQuery> {
  GetExchangeRatesUseCase(this._repository);
  final ExchangeRatesRepository _repository;
  @override
  Future<Either<Failure, PaginatedResult<ExchangeRate>>> call(
    ExchangeRateListQuery params,
  ) => _repository.getRates(params);
}
