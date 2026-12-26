import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';

import 'expense_test_support.dart';

class _Counts extends ExpensesFake {
  _Counts({this.incomplete = false});
  final bool incomplete;
  final queries = <ExpenseQuery>[];

  @override
  Future<Either<Failure, PaginatedResult<Expense>>> list(
    int branch,
    ExpenseQuery query,
  ) async {
    expect(branch, 4);
    queries.add(query);
    final count = {
      1: 2,
      2: 8,
      3: 8,
      4: 5,
      5: 1,
      6: 4,
      7: 100,
      8: 0,
    }[query.categoryId]!;
    return Right(
      PaginatedResult(
        items: const [],
        totalCount: count,
        currentPage: 1,
        totalPages: count,
        totalIsExact: !incomplete,
      ),
    );
  }
}

void main() {
  const categories = [
    ExpenseOption(1, 'Gas'),
    ExpenseOption(2, 'Repairs'),
    ExpenseOption(3, 'Rent'),
    ExpenseOption(4, 'Supplies'),
    ExpenseOption(5, 'Travel'),
    ExpenseOption(6, 'Other expenses'),
    ExpenseOption(7, 'Archived', active: false),
    ExpenseOption(8, 'Never used'),
  ];

  test(
    'quick menu ranks five posted categories by exact count then ID',
    () async {
      final repository = _Counts();
      final options = await ExpensesRepository.quickCategories(
        repository,
        4,
        categories,
      );
      expect(options.map((option) => option.id), [2, 3, 4, 6, 1]);
      expect(repository.queries, hasLength(7));
      expect(
        repository.queries.every(
          (query) => query.status == 'POSTED' && query.pageSize == 1,
        ),
        isTrue,
      );
    },
  );

  test('quick menu does not rank incomplete counts', () async {
    final options = await ExpensesRepository.quickCategories(
      _Counts(incomplete: true),
      4,
      categories,
    );
    expect(options, isEmpty);
  });
}
