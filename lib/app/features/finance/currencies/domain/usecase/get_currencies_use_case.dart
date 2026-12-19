import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';

class GetCurrenciesUseCase
    extends UseCase<PaginatedResult<Currency>, CurrencyListQuery> {
  GetCurrenciesUseCase(this._repository);
  final CurrenciesRepository _repository;
  @override
  Future<Either<Failure, PaginatedResult<Currency>>> call(
    CurrencyListQuery params,
  ) => _repository.getCurrencies(params);
}
