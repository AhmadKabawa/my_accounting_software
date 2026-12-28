import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:dartz/dartz.dart';
import '../domain/ledger_failure_keys.dart';
import '../domain/ledger_models.dart';
import '../domain/ledger_query.dart';
import '../domain/ledger_repository.dart';
import 'accounting_remote.dart';
import 'ledger_remote.dart';

class LedgerRepositoryImpl implements LedgerRepository {
  LedgerRepositoryImpl(this.remote, this.accounting);
  final LedgerRemote remote;
  final AccountingRemote accounting;

  Future<Either<Failure, T>> _read<T>(Future<ApiResult<T>> request) async =>
      (await request).when(success: (value) => Right<Failure, T>(value), failure: (error) {
        final code = error is ApiException ? error.errorCode : null;
        final key = switch (code) {
          'ERP08' => LedgerFailureKeys.closedPeriod,
          'ERP13' => LedgerFailureKeys.invalidState,
          'ERP16' => LedgerFailureKeys.forbidden,
          _ => null,
        };
        return Left<Failure, T>(key == null
            ? ExceptionMapper.map(error) : ValidationFailure(messageKey: key));
      });

  @override
  Future<Either<Failure, PaginatedResult<JournalEntry>>> journals(LedgerQuery q) =>
      _read(remote.journals(q));

  @override
  Future<Either<Failure, PaginatedResult<FiscalPeriod>>> periods(LedgerQuery q) =>
      _read(remote.fiscalPeriods(q));

  @override
  Future<Either<Failure, List<FiscalPeriod>>> periodOptions() =>
      _read(remote.periodOptions());

  @override
  Future<Either<Failure, FiscalPeriod>> periodDetail(int id) async =>
      (await _read(remote.period(id))).fold(
        Left.new, (rows) => rows.length == 1 ? Right(rows.single) : const Left(NotFoundFailure()),
      );

  @override
  Future<Either<Failure, JournalDetail>> journalDetail(int id) async {
    final entry = await _read(remote.related('id', id));
    return entry.fold((failure) async => Left(failure), (rows) async {
      if (rows.length != 1) return const Left(NotFoundFailure());
      final row = rows.single;
      final lines = await _read(remote.journalLines(id));
      return lines.fold((failure) async => Left(failure), (items) async {
        final currency = await _read(accounting.baseCurrency());
        final reversal = await _read(remote.related('reversal_of_id', id));
        final original = row.reversalOfId == null ? null :
            await _read(remote.related('id', row.reversalOfId!));
        return Right(JournalDetail(
          entry: row, lines: items, baseCurrency: currency.getOrElse(() => null),
          original: original?.getOrElse(() => []).firstOrNull,
          reversal: reversal.getOrElse(() => []).firstOrNull,
        ));
      });
    });
  }

  @override
  Future<Either<Failure, Unit>> reverse(int id, String reason) =>
      _read(remote.reverse(id, reason));

  @override
  Future<Either<Failure, int>> generateYear(int year) =>
      _read(remote.generateYear(year));

  @override
  Future<Either<Failure, FiscalPeriod>> transition(FiscalPeriod period, PeriodStatus target) async =>
      (await _read(remote.transition(period, target))).fold(Left.new,
        (rows) => rows.length == 1 ? Right(rows.single) :
          const Left(ValidationFailure(messageKey: LedgerFailureKeys.conflict)));
}
