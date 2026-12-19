import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/datasources/exchange_rates_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/models/exchange_rate_model.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/failures/exchange_rate_failures.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/repositories/exchange_rates_repository.dart';

class ExchangeRatesRepositoryImpl implements ExchangeRatesRepository {
  const ExchangeRatesRepositoryImpl(this._remote);
  final ExchangeRatesRemoteDataSource _remote;
  @override
  Future<Either<Failure, PaginatedResult<ExchangeRate>>> getRates(
    ExchangeRateListQuery q,
  ) async {
    final r = await _remote.getRates(q);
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
  Future<Either<Failure, List<ExchangeRate>>> getLatestApproved() async {
    final r = await _remote.getLatestApproved();
    return r.when(
      success: (items) => Right(items.map((e) => e.toEntity()).toList()),
      failure: (e) => Left(_failure(e)),
    );
  }

  @override
  Future<Either<Failure, ExchangeRate>> create(ExchangeRateDraft d) async =>
      _map(await _remote.create(d));
  @override
  Future<Either<Failure, Unit>> setApproved(int id, bool approved) async {
    final r = await _remote.setApproved(id, approved);
    return r.when(
      success: (_) => Right(unit),
      failure: (e) => Left(_failure(e)),
    );
  }

  Either<Failure, ExchangeRate> _map(ApiResult<ExchangeRateModel> r) => r.when(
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
      return const ExchangeRateSchemaOutdatedFailure();
    if (e is ApiException && e.errorCode == '23505')
      return const ExchangeRateDuplicateFailure();
    if (e is ApiException && e.errorCode == '23503')
      return const ExchangeRateCurrencyReferenceFailure();
    return ExceptionMapper.map(e);
  }
}
