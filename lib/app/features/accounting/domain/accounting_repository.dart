import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart' hide State;
import 'accounting_models.dart';

enum AccountingDataRead { accounts, mappings }

abstract interface class AccountingRepository {
  Future<Either<Failure, AccountingSnapshot>> load();

  /// Retry failed balance-display reads without replacing the rest of the snapshot.
  Future<AccountingSnapshot> retryDisplay(AccountingSnapshot snapshot);

  Future<AccountingSnapshot> retryData(
    AccountingSnapshot snapshot,
    AccountingDataRead read,
  );

  Future<Either<Failure, GlAccount>> save(
    AccountDraft draft, {
    GlAccount? original,
  });

  Future<Either<Failure, AccountMapping>> upsert(
    AccountMapping mapping, {
    AccountMapping? original,
  });

  Future<Either<Failure, Unit>> deleteOverride(AccountMapping mapping);
}
