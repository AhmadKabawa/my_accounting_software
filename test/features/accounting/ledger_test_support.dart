import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_failure_keys.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_models.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_query.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_repository.dart';
import 'package:dartz/dartz.dart';
import 'ledger_domain_test.dart' show journal, period;

class LedgerTestAccess implements AccessRepository {
  LedgerTestAccess(this.permissions, {this.global = false});
  final Set<Permission> permissions;
  final bool global;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(userId: 'test', username: 'test', email: null,
      isSuperAdmin: global, roles: const [], permissions: Set.of(permissions),
      branches: const [AccessBranch(id: 1, code: 'MAIN', name: 'Main', canView: true, canOperate: true)],
      warehouses: const [], posTerminals: const []),
  );
}

Future<AccessCubit> ledgerAccess(Set<Permission> permissions, {bool global = false}) async {
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(LedgerTestAccess(permissions, global: global)));
  await access.load();
  return access;
}

class FakeLedgerRepository implements LedgerRepository {
  JournalEntry entry = journal();
  FiscalPeriod fiscal = period();
  Failure? reverseFailure;
  bool failRead = false;
  bool conflict = false;
  int reverseCalls = 0, transitions = 0, yearCalls = 0, optionCalls = 0;
  int journalDetailCalls = 0, periodDetailCalls = 0;
  int? lastYear;
  final requests = <LedgerQuery>[];
  @override
  Future<Either<Failure, PaginatedResult<JournalEntry>>> journals(LedgerQuery query) async {
    requests.add(query);
    if (failRead) return const Left(ServerFailure());
    final rows = query.status == null || query.status == entry.status.name.toUpperCase() ? [entry] : <JournalEntry>[];
    return Right(PaginatedResult(items: rows, totalCount: rows.length, currentPage: 1, totalPages: 1));
  }
  @override
  Future<Either<Failure, PaginatedResult<FiscalPeriod>>> periods(LedgerQuery query) async {
    final rows = query.status == null || query.status == fiscal.status.name.toUpperCase() ? [fiscal] : <FiscalPeriod>[];
    return Right(PaginatedResult(items: rows, totalCount: rows.length, currentPage: 1, totalPages: 1));
  }
  @override
  Future<Either<Failure, List<FiscalPeriod>>> periodOptions() async {
    optionCalls++;
    return Right([fiscal]);
  }
  @override
  Future<Either<Failure, JournalDetail>> journalDetail(int id) async {
    journalDetailCalls++;
    return failRead
        ? const Left(ServerFailure())
        : Right(JournalDetail(entry: entry, lines: const [], baseCurrency: null));
  }
  @override
  Future<Either<Failure, FiscalPeriod>> periodDetail(int id) async {
    periodDetailCalls++;
    return Right(fiscal);
  }
  @override
  Future<Either<Failure, Unit>> reverse(int id, String reason) async {
    reverseCalls++;
    if (reverseFailure != null) return Left(reverseFailure!);
    entry = journal(status: JournalStatus.reversed);
    return const Right(unit);
  }
  @override
  Future<Either<Failure, int>> generateYear(int year) async {
    yearCalls++; lastYear = year;
    return const Right(12);
  }
  @override
  Future<Either<Failure, FiscalPeriod>> transition(FiscalPeriod periodValue, PeriodStatus target) async {
    transitions++;
    if (conflict) return const Left(ValidationFailure(messageKey: LedgerFailureKeys.conflict));
    fiscal = period(target);
    return Right(fiscal);
  }
}
