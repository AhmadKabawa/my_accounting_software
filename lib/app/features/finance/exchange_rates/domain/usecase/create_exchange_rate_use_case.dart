import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';

class CreateExchangeRateUseCase
    extends UseCase<ExchangeRate, ExchangeRateDraft> {
  CreateExchangeRateUseCase(this._repository);
  final ExchangeRatesRepository _repository;
  @override
  Future<Either<Failure, ExchangeRate>> call(ExchangeRateDraft params) =>
      _repository.create(params);
}
