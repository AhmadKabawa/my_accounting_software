import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';

abstract interface class CurrenciesRepository {
  Future<Either<Failure, PaginatedResult<Currency>>> getCurrencies(
    CurrencyListQuery q,
  );
  Future<Either<Failure, Currency>> createCurrency(CurrencyDraft d);
  Future<Either<Failure, Currency>> updateCurrency(int id, CurrencyDraft d);
  Future<Either<Failure, Unit>> setActive(Currency currency, bool active);
}
