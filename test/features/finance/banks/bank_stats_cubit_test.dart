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

  test('failed bank count reads remain null rather than zero', () async {
    when(() => repository.banks(any())).thenAnswer(
      (_) async => const Left(UnexpectedFailure()),
    );

    await cubit.load(const BankQuery());

    expect(cubit.state.counts['all'], isNull);
    expect(cubit.state.counts['active'], isNull);
    expect(cubit.state.counts['inactive'], isNull);
  });

  test('old bank count response cannot overwrite a newer query', () async {
    final pending =
        <Completer<Either<Failure, PaginatedResult<Bank>>>>[];
    when(() => repository.banks(any())).thenAnswer((_) {
      final completer =
          Completer<Either<Failure, PaginatedResult<Bank>>>();
      pending.add(completer);
      return completer.future;
    });

    final oldRequest = cubit.load(const BankQuery(currencyId: 1));
    final latestRequest = cubit.load(const BankQuery(currencyId: 2));
    expect(pending, hasLength(6));

    for (final completer in pending.skip(3)) {
      completer.complete(Right(_banks(
        const BankQuery(currencyId: 2),
        28,
      )));
    }
    await latestRequest;

    for (final completer in pending.take(3)) {
      completer.complete(Right(_banks(
        const BankQuery(currencyId: 1),
        5,
      )));
    }
    await oldRequest;

    expect(cubit.state.counts['all'], 28);
  });
}
