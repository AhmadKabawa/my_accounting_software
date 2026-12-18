import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';

class SetExchangeRateApprovalParams extends Equatable {
  const SetExchangeRateApprovalParams({
    required this.id,
    required this.isApproved,
  });
  final int id;
  final bool isApproved;
  @override
  List<Object?> get props => [id, isApproved];
}

class SetExchangeRateApprovalUseCase
    extends UseCase<Unit, SetExchangeRateApprovalParams> {
  SetExchangeRateApprovalUseCase(this._repository);
  final ExchangeRatesRepository _repository;
  @override
  Future<Either<Failure, Unit>> call(SetExchangeRateApprovalParams p) =>
      _repository.setApproved(p.id, p.isApproved);
}
