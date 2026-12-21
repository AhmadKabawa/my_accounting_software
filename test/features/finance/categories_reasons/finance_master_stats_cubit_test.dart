import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_cubit.dart';

class _Repository extends Mock implements FinanceMasterRepository {}

const _category = FinanceMasterRow(
  id: 1,
  kind: FinanceMasterKind.expenseCategory,
  name: 'Office',
  active: true,
);

const _reason = FinanceMasterRow(
  id: 2,
  kind: FinanceMasterKind.paymentReason,
  name: 'Supplier',
  active: true,
  appliesTo: 'PAYMENT',
  paymentType: 'SUPPLIER_PAYMENT',
);

PaginatedResult<FinanceMasterRow> _page(
  FinanceMasterQuery query, {
  required int total,
}) => PaginatedResult(
  items: [query.kind == FinanceMasterKind.expenseCategory
      ? _category
      : _reason],
  totalCount: total,
  currentPage: query.page,
  totalPages: total,
);

void main() {
  late _Repository repository;
  late FinanceMasterStatsCubit cubit;

  setUp(() {
    registerFallbackValue(const FinanceMasterQuery());
    repository = _Repository();
    cubit = FinanceMasterStatsCubit(repository);
  });

  tearDown(() => cubit.close());

  test('summary cards use server totalCount rather than loaded page length',
      () async {
    when(() => repository.page(any())).thenAnswer((invocation) async {
      final query =
          invocation.positionalArguments.single as FinanceMasterQuery;
      return Right(_page(query, total: 83));
    });

    await cubit.load(FinanceMasterKind.expenseCategory);

    expect(cubit.state.counts['status:all'], 83);
    expect(cubit.state.counts['status:active'], 83);
    expect(cubit.state.counts['status:inactive'], 83);
    verify(() => repository.page(any(
      that: isA<FinanceMasterQuery>().having(
        (query) => query.pageSize,
        'pageSize',
        1,
      ),
    ))).called(3);
  });

  test('failed count reads stay null so the card renders an em dash',
      () async {
    when(() => repository.page(any())).thenAnswer(
      (_) async => const Left(UnexpectedFailure()),
    );

    await cubit.load(FinanceMasterKind.expenseCategory);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.counts['status:all'], isNull);
    expect(cubit.state.counts['status:active'], isNull);
    expect(cubit.state.counts['status:inactive'], isNull);
  });

  test('payment reason counts include all three dimensions and unset type',
      () async {
    when(() => repository.page(any())).thenAnswer((invocation) async {
      final query =
          invocation.positionalArguments.single as FinanceMasterQuery;
      return Right(_page(query, total: 9));
    });

    await cubit.load(FinanceMasterKind.paymentReason);

    expect(cubit.state.counts.keys, containsAll([
      'status:all',
      'status:active',
      'status:inactive',
      'applies:PAYMENT',
      'applies:EXPENSE',
      'applies:ADJUSTMENT',
      'payment:SUPPLIER_PAYMENT',
      'payment:CUSTOMER_RECEIPT',
      'payment:EMPLOYEE_PAYMENT',
      'payment:OWNER_WITHDRAWAL',
      'payment:OWNER_CONTRIBUTION',
      'payment:REFUND',
      'payment:unset',
    ]));
    expect(cubit.state.counts, hasLength(13));
  });

  test('late response from old kind cannot replace the latest response',
      () async {
    final pending =
        <Completer<Either<Failure, PaginatedResult<FinanceMasterRow>>>>[];
    when(() => repository.page(any())).thenAnswer((_) {
      final completer =
          Completer<Either<Failure, PaginatedResult<FinanceMasterRow>>>();
      pending.add(completer);
      return completer.future;
    });

    final oldRequest = cubit.load(FinanceMasterKind.expenseCategory);
    final latestRequest = cubit.load(FinanceMasterKind.paymentReason);
    expect(pending, hasLength(16));

    for (final completer in pending.skip(3)) {
      completer.complete(Right(_page(
        const FinanceMasterQuery(kind: FinanceMasterKind.paymentReason),
        total: 22,
      )));
    }
    await latestRequest;

    for (final completer in pending.take(3)) {
      completer.complete(Right(_page(
        const FinanceMasterQuery(),
        total: 4,
      )));
    }
    await oldRequest;

    expect(cubit.state.kind, FinanceMasterKind.paymentReason);
    expect(cubit.state.counts['status:all'], 22);
  });
}
