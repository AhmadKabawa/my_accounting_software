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
      (await request).when(success: (value) => Right<Failure, T>(value), failure: (error) {
        final code = error is ApiException ? error.errorCode : null;
        final key = switch (code) {
          '23505' => AccountingFailureKeys.duplicate,
          'ERP14' => AccountingFailureKeys.invalidParent,
          'ERP16' => AccountingFailureKeys.forbidden,
          _ => null,
        };
        return Left<Failure, T>(key == null
            ? ExceptionMapper.map(error)
            : ValidationFailure(messageKey: key));
      });

  @override
  Future<Either<Failure, AccountingSnapshot>> load() async {
    final accountsRequest = _read(remote.readAccounts());
    final mappingsRequest = _read(remote.readMappings());
    final balanceRequest = _read(remote.readBalances());
    final currencyRequest = _read(remote.baseCurrency());
    final totalRequest = _read(remote.countAccounts());
    final activeRequest = _read(remote.countAccounts('is_active'));
    final postableRequest = _read(remote.countAccounts('is_postable'));
    final accounts = await accountsRequest;
    final mappings = await mappingsRequest;
    final balances = await balanceRequest;
    final currency = await currencyRequest;
    final total = await totalRequest;
    final active = await activeRequest;
    final postable = await postableRequest;
    if (accounts.isLeft() && mappings.isLeft()) {
      return accounts.fold((failure) => Left<Failure, AccountingSnapshot>(failure), (_) => throw StateError('unreachable'));
    }
    return Right(AccountingSnapshot(
      accounts: accounts.getOrElse(() => const []),
      mappings: mappings.getOrElse(() => const []),
      balances: balances.fold((_) => {}, (values) => {
        for (final row in values) row.accountId: row,
      }),
      baseCurrency: currency.getOrElse(() => null),
      counts: AccountCounts(
        total.fold((_) => null, (value) => value.totalIsExact ? value.totalCount : null),
        active.fold((_) => null, (value) => value.totalIsExact ? value.totalCount : null),
        postable.fold((_) => null, (value) => value.totalIsExact ? value.totalCount : null),
      ),
      accountsFailure: accounts.fold((failure) => failure, (_) => null),
      mappingsFailure: mappings.fold((failure) => failure, (_) => null),
      balancesFailure: balances.fold((failure) => failure, (_) => null),
      currencyFailure: currency.fold((failure) => failure, (_) => null),
    ));
  }

  @override
  Future<AccountingSnapshot> retryDisplay(AccountingSnapshot snapshot) async {
    if (snapshot.balancesFailure == null && snapshot.currencyFailure == null) {
      return snapshot;
    }
    final balanceRequest = snapshot.balancesFailure == null
        ? null : _read(remote.readBalances());
    final currencyRequest = snapshot.currencyFailure == null
        ? null : _read(remote.baseCurrency());
    final balances = balanceRequest == null ? null : await balanceRequest;
    final currency = currencyRequest == null ? null : await currencyRequest;
    return AccountingSnapshot(
      accounts: snapshot.accounts,
      mappings: snapshot.mappings,
      balances: balances == null ? snapshot.balances : balances.fold(
        (_) => <int, AccountBalance>{},
        (values) => {for (final row in values) row.accountId: row},
      ),
      baseCurrency: currency == null ? snapshot.baseCurrency : currency.getOrElse(() => null),
      counts: snapshot.counts,
      accountsFailure: snapshot.accountsFailure,
      mappingsFailure: snapshot.mappingsFailure,
      balancesFailure: balances == null
          ? snapshot.balancesFailure : balances.fold((failure) => failure, (_) => null),
      currencyFailure: currency == null
          ? snapshot.currencyFailure : currency.fold((failure) => failure, (_) => null),
    );
  }

  @override
  Future<AccountingSnapshot> retryData(
    AccountingSnapshot snapshot,
    AccountingDataRead read,
  ) async {
    final accounts =
        read == AccountingDataRead.accounts && snapshot.accountsFailure != null
        ? await _read(remote.readAccounts())
        : null;
    final mappings =
        read == AccountingDataRead.mappings && snapshot.mappingsFailure != null
        ? await _read(remote.readMappings())
        : null;
    if (accounts == null && mappings == null) return snapshot;
    return AccountingSnapshot(
      accounts: accounts?.getOrElse(() => snapshot.accounts) ?? snapshot.accounts,
      mappings: mappings?.getOrElse(() => snapshot.mappings) ?? snapshot.mappings,
      balances: snapshot.balances,
      baseCurrency: snapshot.baseCurrency,
      counts: snapshot.counts,
      accountsFailure: accounts == null
          ? snapshot.accountsFailure
          : accounts.fold((failure) => failure, (_) => null),
      mappingsFailure: mappings == null
          ? snapshot.mappingsFailure
          : mappings.fold((failure) => failure, (_) => null),
      balancesFailure: snapshot.balancesFailure,
      currencyFailure: snapshot.currencyFailure,
    );
  }

  @override
  Future<Either<Failure, GlAccount>> save(AccountDraft draft, {GlAccount? original}) async =>
      (await _read(remote.save(draft, original))).flatMap((account) => account == null
          ? const Left(ValidationFailure(messageKey: AccountingFailureKeys.accountChanged))
          : Right(account));

  @override
  Future<Either<Failure, AccountMapping>> upsert(
    AccountMapping mapping, {
    AccountMapping? original,
  }) async {
    const changed = ValidationFailure(messageKey: AccountingFailureKeys.mappingChanged);
    final result = await _read(remote.upsert(mapping, original: original));
    return result.fold(
      (failure) => Left(failure.messageKey == AccountingFailureKeys.duplicate ? changed : failure),
      (saved) => saved == null ? const Left(changed) : Right(saved),
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteOverride(AccountMapping mapping) async {
    if (mapping.branchId == null) {
      return const Left(ValidationFailure(messageKey: AccountingFailureKeys.invalid));
    }
    final result = await _read(remote.deleteOverride(mapping));
    return result.flatMap((absent) => absent
        ? const Right(unit)
        : const Left(ValidationFailure(messageKey: AccountingFailureKeys.mappingChanged)));
  }
}
