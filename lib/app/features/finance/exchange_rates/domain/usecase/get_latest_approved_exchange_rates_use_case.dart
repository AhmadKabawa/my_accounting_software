import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case_no_params.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';

class GetLatestApprovedExchangeRatesUseCase
    extends UseCaseNoParams<List<ExchangeRate>> {
  const GetLatestApprovedExchangeRatesUseCase(this._repository);
  final ExchangeRatesRepository _repository;
  @override
  Future<Either<Failure, List<ExchangeRate>>> call() =>
      _repository.getLatestApproved();
}
