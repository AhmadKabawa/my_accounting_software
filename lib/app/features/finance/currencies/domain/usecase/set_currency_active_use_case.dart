import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';

class SetCurrencyActiveParams extends Equatable {
  const SetCurrencyActiveParams({
    required this.currency,
    required this.isActive,
  });
  final Currency currency;
  final bool isActive;
  @override
  List<Object?> get props => [currency, isActive];
}

class SetCurrencyActiveUseCase extends UseCase<Unit, SetCurrencyActiveParams> {
  SetCurrencyActiveUseCase(this._repository);
  final CurrenciesRepository _repository;
  @override
  Future<Either<Failure, Unit>> call(SetCurrencyActiveParams p) =>
      _repository.setActive(p.currency, p.isActive);
}
