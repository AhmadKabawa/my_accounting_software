import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failures.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/failures/exchange_rate_failures.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';

class FakeCurrencyRepository implements CurrenciesRepository {
  final queries = <CurrencyListQuery>[];
  final statusUpdates = <({int id, bool active})>[];
  Currency? createdCurrency;
  @override
  Future<Either<Failure, PaginatedResult<Currency>>> getCurrencies(
    CurrencyListQuery q,
  ) async {
    queries.add(q);
    return Right(
      PaginatedResult(
        items: const [],
        totalCount: 0,
        currentPage: q.page,
        totalPages: 0,
      ),
    );
  }

  @override
  Future<Either<Failure, Currency>> createCurrency(CurrencyDraft d) =>
      Future.value(
        createdCurrency == null
            ? const Left(CurrencyDuplicateFailure())
            : Right(createdCurrency!),
      );
  @override
  Future<Either<Failure, Currency>> updateCurrency(int id, CurrencyDraft d) =>
      Future.value(
        createdCurrency == null
            ? const Left(CurrencyDuplicateFailure())
            : Right(createdCurrency!),
      );
  @override
  Future<Either<Failure, Unit>> setActive(Currency c, bool active) async {
    statusUpdates.add((id: c.id, active: active));
    return const Right(unit);
  }
}

class FakeExchangeRatesRepository implements ExchangeRatesRepository {
  final queries = <ExchangeRateListQuery>[];
  final approvals = <({int id, bool approved})>[];
  ExchangeRate? createdRate;
  @override
  Future<Either<Failure, PaginatedResult<ExchangeRate>>> getRates(
    ExchangeRateListQuery q,
  ) async {
    queries.add(q);
    return Right(
      PaginatedResult(
        items: const [],
        totalCount: 0,
        currentPage: q.page,
        totalPages: 0,
      ),
    );
  }

  @override
  Future<Either<Failure, List<ExchangeRate>>> getLatestApproved() =>
      Future.value(const Right([]));
  @override
  Future<Either<Failure, ExchangeRate>> create(ExchangeRateDraft d) =>
      Future.value(
        createdRate == null
            ? const Left(ExchangeRateDuplicateFailure())
            : Right(createdRate!),
      );
  @override
  Future<Either<Failure, Unit>> setApproved(int id, bool approved) async {
    approvals.add((id: id, approved: approved));
    return const Right(unit);
  }
}
