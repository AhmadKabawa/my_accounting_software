import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';

class UpdateCurrencyParams extends Equatable {
  const UpdateCurrencyParams({required this.id, required this.draft});
  final int id;
  final CurrencyDraft draft;
  @override
  List<Object?> get props => [id, draft];
}

class UpdateCurrencyUseCase extends UseCase<Currency, UpdateCurrencyParams> {
  UpdateCurrencyUseCase(this._repository);
  final CurrenciesRepository _repository;
  @override
  Future<Either<Failure, Currency>> call(UpdateCurrencyParams p) =>
      _repository.updateCurrency(p.id, p.draft);
}
