import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';

abstract interface class BanksRepository {
  Future<Either<Failure, Bank?>> byId(int id);
  Future<Either<Failure, PaginatedResult<Bank>>> banks(BankQuery query);
  Future<Either<Failure, PaginatedResult<BankAccount>>> accounts(
    int bankId,
    BankQuery query,
  );
  Future<Either<Failure, Bank>> saveBank(BankDraft draft, {int? id});
  Future<Either<Failure, Bank>> setBankActive(Bank bank, bool active);
  Future<Either<Failure, BankAccount>> saveAccount(
    BankAccountDraft draft, {
    BankAccount? original,
  });
  Future<Either<Failure, BankAccount>> setAccountActive(
    BankAccount account,
    bool active,
  );
  Future<Either<Failure, PaginatedResult<BankReference>>> references(
    BankReferenceKind kind,
    String search,
    int page, {
    List<int>? branchIds,
  });
}

