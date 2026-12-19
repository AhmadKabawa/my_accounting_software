import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/currencies/data/datasources/currencies_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/currencies/data/models/currency_model.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failures.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';

class CurrenciesRepositoryImpl implements CurrenciesRepository {
  const CurrenciesRepositoryImpl(this._remote);
  final CurrenciesRemoteDataSource _remote;
  @override
  Future<Either<Failure, PaginatedResult<Currency>>> getCurrencies(
    CurrencyListQuery q,
  ) async {
    final r = await _remote.getCurrencies(q);
    return r.when(
      success: (p) => Right(
        PaginatedResult(
          items: p.items.map((e) => e.toEntity()).toList(),
          totalCount: p.totalCount,
          currentPage: p.currentPage,
          totalPages: p.totalPages,
          isFromCache: p.isFromCache,
        ),
      ),
      failure: (e) => Left(_failure(e)),
    );
  }

  @override
  Future<Either<Failure, Currency>> createCurrency(CurrencyDraft d) async =>
      _mapCurrency(await _remote.createCurrency(d));
  @override
  Future<Either<Failure, Currency>> updateCurrency(
    int id,
    CurrencyDraft d,
  ) async => _mapCurrency(await _remote.updateCurrency(id, d));
  @override
  Future<Either<Failure, Unit>> setActive(Currency c, bool active) async {
    if (!active && c.isBase)
      return const Left(CurrencyBaseCannotDeactivateFailure());
    if (!active) {
      final check = await _remote.hasActivePriceLists(c.id);
      final blocked = check.when(success: (used) => used, failure: (_) => true);
      if (blocked) {
        final error = check.when(success: (_) => null, failure: (e) => e);
        return error == null
            ? const Left(CurrencyInUseFailure())
            : Left(_failure(error));
      }
    }
    final r = await _remote.setActive(c.id, active);
    return r.when(
      success: (_) => Right(unit),
      failure: (e) => Left(_failure(e)),
    );
  }

  Either<Failure, Currency> _mapCurrency(ApiResult<CurrencyModel> r) => r.when(
    success: (m) => Right(m.toEntity()),
    failure: (e) => Left(_failure(e)),
  );
  Failure _failure(AppException e) {
    if (e is ApiException &&
        const {
          '42703',
          '42P01',
          'PGRST200',
          'PGRST204',
          'PGRST205',
        }.contains(e.errorCode))
      return const CurrencySchemaOutdatedFailure();
    if (e is ApiException && e.errorCode == '23505')
      return const CurrencyDuplicateFailure();
    if (e is ApiException && e.errorCode == '23503')
      return const CurrencyCountryReferenceFailure();
    if (e is ApiException && e.errorCode == '23514') {
      if (e.message.contains('Currency is used by an active price list'))
        return const CurrencyInUseFailure();
      if (e.message.contains('Base currency cannot be deactivated'))
        return const CurrencyBaseCannotDeactivateFailure();
    }
    return ExceptionMapper.map(e);
  }
}
