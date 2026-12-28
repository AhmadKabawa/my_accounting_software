import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:dartz/dartz.dart';
import '../domain/accounting_failure_keys.dart';
import '../domain/accounting_models.dart';
import '../domain/accounting_repository.dart';
import 'accounting_remote.dart';

class AccountingRepositoryImpl implements AccountingRepository {
  AccountingRepositoryImpl(this.remote);
  final AccountingRemote remote;

  Future<Either<Failure, T>> _read<T>(Future<ApiResult<T>> request) async =>
      (await request).when(success: Right.new, failure: (error) {
        final code = error is ApiException ? error.errorCode : null;
        final key = switch (code) {
          '23505' => AccountingFailureKeys.duplicate,
          'ERP14' => AccountingFailureKeys.invalidParent,
          'ERP16' => AccountingFailureKeys.forbidden,
          _ => null,
        };
        return Left(key == null
            ? ExceptionMapper.map(error)
            : ValidationFailure(messageKey: key));
      });

  @override
  Future<Either<Failure, AccountingSnapshot>> load() async {
    final accounts = await _read(remote.readAccounts());
    final mappings = await _read(remote.readMappings());
    final balances = await _read(remote.readBalances());
    final currency = await _read(remote.baseCurrency());
    return accounts.flatMap((rows) => mappings.map((links) => AccountingSnapshot(
      accounts: rows,
      mappings: links,
      balances: balances.fold((_) => {}, (values) => {
        for (final row in values) row.accountId: row,
      }),
      baseCurrency: currency.fold((_) => null, (value) => value),
    )));
  }

  @override
  Future<Either<Failure, GlAccount>> save(AccountDraft draft, {GlAccount? original}) =>
      _read(remote.save(draft, original));

  @override
  Future<Either<Failure, AccountMapping>> upsert(AccountMapping mapping) =>
      _read(remote.upsert(mapping));

  @override
  Future<Either<Failure, Unit>> deleteOverride(AccountMapping mapping) =>
      mapping.branchId == null
      ? Future.value(const Left(ValidationFailure(messageKey: AccountingFailureKeys.invalid)))
      : _read(remote.deleteOverride(mapping));
}
