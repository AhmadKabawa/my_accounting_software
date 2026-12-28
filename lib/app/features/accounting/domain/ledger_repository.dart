import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:dartz/dartz.dart';
import 'ledger_models.dart';
import 'ledger_query.dart';

abstract interface class LedgerRepository {
  Future<Either<Failure, PaginatedResult<JournalEntry>>> journals(LedgerQuery query);
  Future<Either<Failure, PaginatedResult<FiscalPeriod>>> periods(LedgerQuery query);
  Future<Either<Failure, List<FiscalPeriod>>> periodOptions();
  Future<Either<Failure, JournalDetail>> journalDetail(int id);
  Future<Either<Failure, FiscalPeriod>> periodDetail(int id);
  Future<Either<Failure, Unit>> reverse(int id, String reason);
  Future<Either<Failure, int>> generateYear(int year);
  Future<Either<Failure, FiscalPeriod>> transition(
    FiscalPeriod period, PeriodStatus target,
  );
}
