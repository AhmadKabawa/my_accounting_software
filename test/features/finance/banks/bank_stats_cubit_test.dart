import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_cubit.dart';

class _Repository extends Mock implements BanksRepository {}

const _bank = Bank(
  id: 1,
  draft: BankDraft(name: 'Main bank'),
  active: true,
);

PaginatedResult<Bank> _banks(BankQuery query, int total) => PaginatedResult(
  items: const [_bank],
  totalCount: total,
  currentPage: query.page,
  totalPages: total,
);

void main() {
  late _Repository repository;
  late BankStatsCubit cubit;

  setUp(() {
    registerFallbackValue(const BankQuery());
    repository = _Repository();
    cubit = BankStatsCubit(repository);
  });

  tearDown(() => cubit.close());

  test('bank cards use server totalCount rather than the loaded page length',
      () async {
    when(() => repository.banks(any())).thenAnswer((invocation) async {
      final query = invocation.positionalArguments.single as BankQuery;
      return Right(_banks(query, 64));
    });

    await cubit.load(const BankQuery());

    expect(cubit.state.counts['all'], 64);
    expect(cubit.state.counts['active'], 64);
    expect(cubit.state.counts['inactive'], 64);
  });

  test('account counts retain the bank and currency server scope', () async {
    final scoped = BankStatsCubit(repository, bankId: 7);
    addTearDown(scoped.close);
    when(() => repository.accounts(7, any())).thenAnswer((invocation) async {
      final query = invocation.positionalArguments[1] as BankQuery;
      expect(query.currencyId, 5);
      return Right(PaginatedResult(
        items: const [],
        totalCount: 19,
        currentPage: query.page,
        totalPages: 19,
      ));
    });

    await scoped.load(const BankQuery(currencyId: 5));

    expect(scoped.state.counts['all'], 19);
    expect(scoped.state.counts['active'], 19);
    expect(scoped.state.counts['inactive'], 19);
  });

  test('failed bank count reads remain null rather than zero', () async {
    when(() => repository.banks(any())).thenAnswer(
      (_) async => const Left(UnexpectedFailure()),
    );

    await cubit.load(const BankQuery());

    expect(cubit.state.counts['all'], isNull);
    expect(cubit.state.counts['active'], isNull);
    expect(cubit.state.counts['inactive'], isNull);
  });

  test('thrown bank count requests remain unavailable', () async {
    when(() => repository.banks(any())).thenThrow(StateError('offline'));

    await cubit.load(const BankQuery());

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.counts['all'], isNull);
  });

  test('old bank count response cannot overwrite a newer query',
      () async {
    final scoped = BankStatsCubit(repository, bankId: 7);
    addTearDown(scoped.close);
    final pending =
        <Completer<Either<Failure, PaginatedResult<BankAccount>>>>[];
    when(() => repository.accounts(7, any())).thenAnswer((_) {
      final completer =
          Completer<Either<Failure, PaginatedResult<BankAccount>>>();
      pending.add(completer);
      return completer.future;
    });

    final oldRequest = scoped.load(const BankQuery(currencyId: 1));
    final latestRequest = scoped.load(const BankQuery(currencyId: 2));
    expect(pending, hasLength(6));

    for (final completer in pending.skip(3)) {
      completer.complete(Right(PaginatedResult<BankAccount>(
        items: const [],
        totalCount: 28,
        currentPage: 1,
        totalPages: 28,
      )));
    }
    await latestRequest;

    for (final completer in pending.take(3)) {
      completer.complete(Right(PaginatedResult<BankAccount>(
        items: const [],
        totalCount: 5,
        currentPage: 1,
        totalPages: 5,
      )));
    }
    await oldRequest;

    expect(scoped.state.counts['all'], 28);
  });
}
