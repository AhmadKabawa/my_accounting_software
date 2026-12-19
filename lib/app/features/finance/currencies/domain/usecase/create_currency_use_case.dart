import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';

class CreateCurrencyUseCase extends UseCase<Currency, CurrencyDraft> {
  CreateCurrencyUseCase(this._repository);
  final CurrenciesRepository _repository;
  @override
  Future<Either<Failure, Currency>> call(CurrencyDraft params) =>
      _repository.createCurrency(params);
}
